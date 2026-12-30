import 'dart:convert';

import '../../../core/storage/key_value_store.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/character.dart';
import '../domain/entities/game_server.dart';
import '../domain/entities/user.dart';
import '../domain/services/account_api.dart';
import 'account_codecs.dart';

/// Server giả nằm ngay trong máy, không dùng mạng. Dữ liệu để ngoài bản lưu của
/// game như một server thật, nên đăng xuất hay đổi người chơi vẫn còn.
class FakeAccountApi implements AccountApi {
  FakeAccountApi(
    this._store, {
    required this._now,
    required this._newId,
    this.delay = Duration.zero,
  });

  static const key = 'server.fake';

  static const _servers = [
    GameServer.first,
    GameServer(
      id: 's2',
      code: 'S2',
      name: 'Trường Bản',
      status: ServerStatus.busy,
    ),
    GameServer(
      id: 's3',
      code: 'S3',
      name: 'Xích Bích',
      status: ServerStatus.fresh,
    ),
    GameServer(id: 's4', code: 'S4', name: 'Kinh Châu'),
  ];

  final KeyValueStore _store;
  final DateTime Function() _now;
  final String Function() _newId;

  /// Thời gian chờ mỗi lần gọi, để thấy được lúc đang tải.
  final Duration delay;

  late Map<String, Object?> _data = {
    // Kinh Châu bảo trì sẵn để thử được ngay.
    'down': <Object?>['s4'],
    ...decodeObject(_store.read(key)),
  };

  // Các lỗi để thử

  bool get isOffline => _data.readBool('offline', fallback: false);
  set isOffline(bool value) => _save({'offline': value});

  bool isDown(String serverId) =>
      _data.readList<String>('down').contains(serverId);

  void setDown(String serverId, {required bool isDown}) => _save({
    'down': [
      for (final id in _data.readList<String>('down'))
        if (id != serverId) id,
      if (isDown) serverId,
    ],
  });

  void expireSession() => _save({'session': null});

  // AccountApi

  @override
  Future<User> signIn(String secret) async {
    await _reach();
    final users = _data.readObject('users');
    if (decodeUser(users.readObject(secret)) case final user?) {
      _save({'session': user.id});
      return user;
    }
    final user = User(
      id: _newId(),
      // Không trùng nhau vì tăng dần; nhân với số lẻ để không đoán được số kế.
      publicCode: '${10000000 + (users.length + 1) * 7654321 % 90000000}',
      identities: [(kind: IdentityKind.anonymous, linkedAt: _now())],
    );
    _save({
      'users': {...users, secret: encodeUser(user)},
      'session': user.id,
    });
    return user;
  }

  @override
  Future<void> signOut() async {
    await _reach();
    _save({'session': null});
  }

  @override
  Future<void> deleteUser() async {
    await _reach();
    final userId = _session;
    final users = _data.readObject('users');
    final saves = _data.readObject('saves');
    _save({
      'users': {
        for (final MapEntry(:key, :value) in users.entries)
          if (users.readObject(key).readString('id') != userId) key: value,
      },
      'saves': {
        for (final MapEntry(:key, :value) in saves.entries)
          if (!key.startsWith('$userId/')) key: value,
      },
      'session': null,
    });
  }

  @override
  Future<List<ServerEntry>> servers() async {
    await _reach();
    final userId = _data.readString('session');
    return [
      for (final server in _servers)
        (
          server: _statusOf(server),
          character: userId == null
              ? null
              : _saveOf(userId, server.id)?.character,
        ),
    ];
  }

  @override
  Future<void> enter(String serverId) async {
    await _reach();
    _checkOpen(serverId);
    _session;
  }

  @override
  Future<CloudSave?> pull(String serverId) async {
    await _reach();
    _checkOpen(serverId);
    return _saveOf(_session, serverId);
  }

  @override
  Future<int> push(
    String serverId, {
    required int baseRevision,
    required String payload,
    required Character character,
  }) async {
    await _reach();
    _checkOpen(serverId);
    final userId = _session;
    if ((_saveOf(userId, serverId)?.revision ?? 0) != baseRevision) {
      throw const AccountException(AccountError.saveConflict);
    }
    final revision = baseRevision + 1;
    _save({
      'saves': {
        ..._data.readObject('saves'),
        '$userId/$serverId': {
          'revision': revision,
          'payload': payload,
          'character': encodeCharacter(character),
        },
      },
    });
    return revision;
  }

  Future<void> _reach() async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (isOffline) throw const AccountException(AccountError.offline);
  }

  String get _session =>
      _data.readString('session') ??
      (throw const AccountException(AccountError.sessionExpired));

  DateTime get _until {
    final now = _now();
    return DateTime(now.year, now.month, now.day, now.hour + 2);
  }

  GameServer _statusOf(GameServer server) => isDown(server.id)
      ? GameServer(
          id: server.id,
          code: server.code,
          name: server.name,
          status: ServerStatus.maintenance,
          maintenanceUntil: _until,
        )
      : server;

  void _checkOpen(String serverId) {
    if (isDown(serverId)) {
      throw AccountException(AccountError.maintenance, until: _until);
    }
  }

  CloudSave? _saveOf(String userId, String serverId) {
    final json = _data.readObject('saves').readObject('$userId/$serverId');
    final payload = json.readString('payload');
    if (payload == null) return null;
    return (
      revision: json.readInt('revision'),
      payload: payload,
      character: decodeCharacter(json.readObject('character')),
    );
  }

  void _save(Map<String, Object?> changes) {
    _data = {..._data, ...changes};
    _store.write(key, jsonEncode(_data));
  }
}
