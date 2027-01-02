import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../../core/utils/json_reader.dart';
import '../domain/entities/character.dart';
import '../domain/entities/game_server.dart';
import '../domain/entities/user.dart';
import '../domain/services/account_api.dart';
import 'account_codecs.dart';

typedef _Reply = ({int status, Map<String, Object?> body});

/// Server thật. Token chỉ giữ trong bộ nhớ: mỗi lần mở app đăng nhập lại bằng
/// bí mật của tài khoản.
class HttpAccountApi implements AccountApi {
  HttpAccountApi(
    this._base, {
    HttpClient? client,
    this.timeout = const Duration(seconds: 15),
  }) : _client = client ?? HttpClient() {
    _client.connectionTimeout = timeout;
  }

  final Uri _base;
  final HttpClient _client;
  final Duration timeout;

  String? _accessToken;
  String? _refreshToken;

  /// Mỗi nhân vật một token riêng, theo mã server.
  final _playerTokens = <String, String>{};

  void close() => _client.close(force: true);

  @override
  Future<User> signIn(String secret) async {
    _forget();
    final body = _check(
      await _send('POST', '/v1/auth/anonymous', body: {'secret': secret}),
    );
    _keepTokens(body);
    final user = body.readObject('user');
    return User(
      id: _required(user, 'id'),
      publicCode: _required(user, 'publicCode'),
      identities: [
        for (final it in user.readList<Map<String, Object?>>('identities'))
          if (it.readEnum('provider', IdentityKind.values) case final kind?)
            (kind: kind, linkedAt: _timeOf(it, 'linkedAt') ?? DateTime(0)),
      ],
    );
  }

  @override
  Future<void> signOut() async {
    if (_accessToken == null) return;
    try {
      await _asUser('POST', '/v1/auth/logout');
    } finally {
      _forget();
    }
  }

  @override
  Future<void> deleteUser() async {
    await _asUser('DELETE', '/v1/me');
    _forget();
  }

  @override
  Future<List<ServerEntry>> servers() async {
    final body = _accessToken == null
        ? _check(await _send('GET', '/v1/servers'))
        : await _asUser('GET', '/v1/servers');
    return [
      for (final it in body.readList<Map<String, Object?>>('servers'))
        (
          server: GameServer(
            id: _required(it, 'id'),
            code: _required(it, 'code'),
            name: _required(it, 'name'),
            status:
                it.readEnum('status', ServerStatus.values) ?? ServerStatus.open,
            maintenanceUntil: _timeOf(it, 'maintenanceUntil'),
          ),
          character: it['character'] == null
              ? null
              : _characterOf(it.readObject('character')),
        ),
    ];
  }

  @override
  Future<void> enter(String serverId) async {
    final path = '/v1/servers/${Uri.encodeComponent(serverId)}/enter';
    final body = await _asUser('POST', path);
    _playerTokens[serverId] = _required(body, 'accessToken');
  }

  @override
  Future<CloudSave?> pull(String serverId) async {
    final body = await _asPlayer(serverId, 'GET', '/v1/save');
    if (body['save'] == null) return null;
    final save = body.readObject('save');
    return (
      revision: save.readInt('revision'),
      payload: _required(save, 'payload'),
      character: _characterOf(save.readObject('character')),
    );
  }

  @override
  Future<int> push(
    String serverId, {
    required int baseRevision,
    required String payload,
    required Character character,
  }) async {
    final body = await _asPlayer(
      serverId,
      'PUT',
      '/v1/save',
      body: {
        'baseRevision': baseRevision,
        'payload': payload,
        'character': {
          ...encodeCharacter(character),
          'playedAt': character.playedAt.toUtc().toIso8601String(),
        },
      },
    );
    return body.readInt('revision');
  }

  // Gọi bằng token

  /// Token sống 15 phút, hết thì đổi một lần rồi gọi lại. Không đổi được thì
  /// nơi gọi tự đăng nhập lại.
  Future<Map<String, Object?>> _asUser(String method, String path) async {
    if (_accessToken == null) {
      throw const AccountException(AccountError.sessionExpired);
    }
    var reply = await _send(method, path, token: _accessToken);
    if (reply.status == HttpStatus.unauthorized) {
      await _refresh();
      reply = await _send(method, path, token: _accessToken);
    }
    return _check(reply);
  }

  Future<Map<String, Object?>> _asPlayer(
    String serverId,
    String method,
    String path, {
    Map<String, Object?>? body,
  }) async {
    if (_playerTokens[serverId] == null) await enter(serverId);
    var reply = await _send(
      method,
      path,
      token: _playerTokens[serverId],
      body: body,
    );
    if (reply.status == HttpStatus.unauthorized) {
      await enter(serverId);
      reply = await _send(
        method,
        path,
        token: _playerTokens[serverId],
        body: body,
      );
    }
    return _check(reply);
  }

  Future<void> _refresh() async {
    final token = _refreshToken;
    _forget();
    if (token == null) {
      throw const AccountException(AccountError.sessionExpired);
    }
    final reply = await _send(
      'POST',
      '/v1/auth/refresh',
      body: {'refreshToken': token},
    );
    _keepTokens(_check(reply));
  }

  void _keepTokens(Map<String, Object?> body) {
    _accessToken = _required(body, 'accessToken');
    _refreshToken = _required(body, 'refreshToken');
  }

  void _forget() {
    _accessToken = null;
    _refreshToken = null;
    _playerTokens.clear();
  }

  // Mạng

  Future<_Reply> _send(
    String method,
    String path, {
    String? token,
    Map<String, Object?>? body,
  }) async {
    try {
      return await _exchange(method, path, token, body).timeout(timeout);
    } on IOException {
      // Gồm cả không có mạng, đứt giữa chừng và chứng chỉ sai.
      throw const AccountException(AccountError.offline);
    } on TimeoutException {
      throw const AccountException(AccountError.offline);
    } on FormatException {
      // Trả lời không phải JSON: thường là trang chặn của wifi công cộng.
      throw const AccountException(AccountError.offline);
    }
  }

  Future<_Reply> _exchange(
    String method,
    String path,
    String? token,
    Map<String, Object?>? body,
  ) async {
    final request = await _client.openUrl(method, _base.resolve(path));
    // Chuyển hướng sẽ mang token tới nơi khác.
    request.followRedirects = false;
    if (token != null) {
      request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
    }
    if (body != null) {
      final bytes = utf8.encode(jsonEncode(body));
      request.headers.contentType = ContentType.json;
      request.contentLength = bytes.length;
      request.add(bytes);
    }
    final response = await request.close();
    final text = await utf8.decodeStream(response);
    final json = text.isEmpty ? null : jsonDecode(text);
    return (
      status: response.statusCode,
      body: json is Map<String, Object?> ? json : const <String, Object?>{},
    );
  }

  Map<String, Object?> _check(_Reply reply) {
    final (:status, :body) = reply;
    if (status >= 200 && status < 300) return body;
    throw switch (body.readString('code')) {
      'MAINTENANCE' => AccountException(
        AccountError.maintenance,
        until: _timeOf(body, 'until'),
      ),
      'UNAUTHORIZED' ||
      'NO_CHARACTER' => const AccountException(AccountError.sessionExpired),
      'SAVE_CONFLICT' => const AccountException(AccountError.saveConflict),
      'SAVE_VERSION_TOO_OLD' => const AccountException(AccountError.appTooOld),
      // Server lỗi hoặc đang quá tải: với người chơi cũng là chưa nối được, tiến
      // trình vẫn nằm trên máy.
      _ => const AccountException(AccountError.offline),
    };
  }

  /// Thiếu thứ bắt buộc thì coi như không nối được, không đoán.
  static String _required(Map<String, Object?> json, String key) =>
      json.readString(key) ??
      (throw const AccountException(AccountError.offline));

  static DateTime? _timeOf(Map<String, Object?> json, String key) =>
      DateTime.tryParse(json.readString(key) ?? '')?.toLocal();

  static Character _characterOf(Map<String, Object?> json) => decodeCharacter({
    ...json,
    'playedAt': _timeOf(json, 'playedAt')?.millisecondsSinceEpoch ?? 0,
  });
}
