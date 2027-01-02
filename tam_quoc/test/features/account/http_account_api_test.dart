import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/features/account/data/http_account_api.dart';
import 'package:tam_quoc/features/account/domain/entities/character.dart';
import 'package:tam_quoc/features/account/domain/entities/game_server.dart';
import 'package:tam_quoc/features/account/domain/services/account_api.dart';

typedef _Call = ({String line, String? token, Object? body});

void main() {
  late HttpServer server;
  late HttpAccountApi api;
  late List<_Call> calls;
  late Map<String, (int, Object?) Function(_Call call)> routes;

  final playedAt = DateTime.utc(2027, 1, 2, 3);
  final character = Character(
    name: 'Lê Thử',
    faceId: 'trieu_van',
    level: 3,
    stage: 12,
    heroes: 4,
    playedAt: playedAt,
  );
  final characterJson = {
    'name': 'Lê Thử',
    'faceId': 'trieu_van',
    'level': 3,
    'stage': 12,
    'heroes': 4,
    'playedAt': '2027-01-02T03:00:00.000Z',
  };
  (int, Object?) fail(int status, String code, [Map<String, Object?>? more]) =>
      (status, {'code': code, 'message': '', ...?more});
  Matcher throwsAccount(AccountError error) =>
      throwsA(isA<AccountException>().having((it) => it.error, 'error', error));

  setUp(() async {
    calls = [];
    var tokens = 0;
    Map<String, Object?> newTokens() => {
      'accessToken': 'a${++tokens}',
      'refreshToken': 'r$tokens',
      'expiresIn': 900,
    };
    routes = {
      'POST /v1/auth/anonymous': (_) => (
        200,
        {
          'user': {
            'id': 'u1',
            'publicCode': '12345678',
            'identities': [
              {'provider': 'anonymous', 'linkedAt': '2027-01-02T03:00:00.000Z'},
            ],
          },
          ...newTokens(),
        },
      ),
      'POST /v1/auth/refresh': (_) => (200, newTokens()),
      'POST /v1/servers/s1/enter': (_) => (200, {'accessToken': 'p1'}),
      'POST /v1/servers/s2/enter': (_) => (200, {'accessToken': 'p2'}),
    };
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      final text = await utf8.decodeStream(request);
      final _Call call = (
        line: '${request.method} ${request.uri.path}',
        token: request.headers
            .value('authorization')
            ?.replaceFirst('Bearer ', ''),
        body: text.isEmpty ? null : jsonDecode(text),
      );
      calls.add(call);
      final (status, body) =
          routes[call.line]?.call(call) ?? fail(404, 'NOT_FOUND');
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..write(body is String || body == null ? body ?? '' : jsonEncode(body));
      await request.response.close();
    });
    api = HttpAccountApi(
      Uri.parse('http://127.0.0.1:${server.port}'),
      timeout: const Duration(seconds: 2),
    );
  });
  tearDown(() async {
    api.close();
    await server.close(force: true);
  });

  test('đăng nhập, lấy danh sách server và nhân vật', () async {
    routes['GET /v1/servers'] = (_) => (
      200,
      {
        'servers': [
          {
            'id': 's1',
            'code': 'S1',
            'name': 'Đào Viên',
            'status': 'fresh',
            'maintenanceUntil': null,
            'character': characterJson,
          },
          {
            'id': 's4',
            'code': 'S4',
            'name': 'Kinh Châu',
            'status': 'maintenance',
            'maintenanceUntil': '2027-01-02T05:00:00.000Z',
            'character': null,
          },
        ],
      },
    );
    await api.servers();
    expect(calls.single.token, isNull);

    final user = await api.signIn('bi-mat');
    expect(
      (user.id, user.publicCode, user.isAnonymous),
      ('u1', '12345678', true),
    );
    final [first, last] = await api.servers();
    expect(calls.last.token, 'a1');
    expect(first.server.status, ServerStatus.fresh);
    expect(first.character?.name, 'Lê Thử');
    expect(first.character?.playedAt.toUtc(), playedAt);
    expect(last.server.isDown, isTrue);
    expect(last.server.maintenanceUntil?.toUtc().hour, 5);
    expect(last.character, isNull);
  });

  test('mỗi server dùng token riêng, tự vào server khi chưa có', () async {
    routes['GET /v1/save'] = (_) => (200, {'save': null});
    await api.signIn('bi-mat');
    await api.enter('s1');
    expect(await api.pull('s1'), isNull);
    expect(calls.last.token, 'p1');
    await api.pull('s2');
    expect(calls.last.token, 'p2');
  });

  test('gửi và nhận bản lưu nguyên vẹn', () async {
    const payload = '{"version":2,  "sections":{"tên":"Lê"}}';
    routes['PUT /v1/save'] = (_) => (200, {'revision': 8});
    routes['GET /v1/save'] = (_) => (
      200,
      {
        'save': {'revision': 8, 'payload': payload, 'character': characterJson},
      },
    );
    await api.signIn('bi-mat');
    final revision = await api.push(
      's1',
      baseRevision: 7,
      payload: payload,
      character: character,
    );
    expect(revision, 8);
    expect(calls.last.body, {
      'baseRevision': 7,
      'payload': payload,
      'character': characterJson,
    });
    final save = (await api.pull('s1'))!;
    expect(
      (save.revision, save.payload, save.character.stage),
      (8, payload, 12),
    );
  });

  test('token hết hạn thì đổi một lần rồi gọi lại', () async {
    routes['POST /v1/servers/s1/enter'] = (call) => call.token == 'a1'
        ? fail(401, 'UNAUTHORIZED')
        : (200, {'accessToken': 'p-${call.token}'});
    routes['GET /v1/save'] = (call) =>
        call.token == 'p-a2' ? (200, {'save': null}) : fail(401, '');
    await api.signIn('bi-mat');
    await api.pull('s1');
    expect(calls.map((it) => it.line), [
      'POST /v1/auth/anonymous',
      'POST /v1/servers/s1/enter',
      'POST /v1/auth/refresh',
      'POST /v1/servers/s1/enter',
      'GET /v1/save',
    ]);
    expect(calls[2].body, {'refreshToken': 'r1'});
  });

  test('không đổi được token thì báo hết phiên', () async {
    routes['GET /v1/servers'] = (_) => fail(401, 'UNAUTHORIZED');
    routes['POST /v1/auth/refresh'] = (_) => fail(401, 'UNAUTHORIZED');
    await api.signIn('bi-mat');
    await expectLater(
      api.servers(),
      throwsAccount(AccountError.sessionExpired),
    );
    await expectLater(
      api.enter('s1'),
      throwsAccount(AccountError.sessionExpired),
    );
  });

  test('mã lỗi của server thành lỗi app hiểu được', () async {
    await api.signIn('bi-mat');
    for (final (status, code, error) in [
      (409, 'SAVE_CONFLICT', AccountError.saveConflict),
      (409, 'SAVE_VERSION_TOO_OLD', AccountError.appTooOld),
      (503, 'MAINTENANCE', AccountError.maintenance),
      (500, 'INTERNAL', AccountError.offline),
      (429, 'TOO_MANY_REQUESTS', AccountError.offline),
    ]) {
      routes['PUT /v1/save'] = (_) => fail(status, code);
      await expectLater(
        api.push('s1', baseRevision: 0, payload: '{}', character: character),
        throwsAccount(error),
        reason: code,
      );
    }
  });

  test('bảo trì kèm giờ xong dự kiến', () async {
    routes['POST /v1/servers/s1/enter'] = (_) =>
        fail(503, 'MAINTENANCE', {'until': '2027-01-02T05:00:00.000Z'});
    await api.signIn('bi-mat');
    await expectLater(
      api.enter('s1'),
      throwsA(
        isA<AccountException>().having(
          (it) => it.until?.toUtc(),
          'until',
          DateTime.utc(2027, 1, 2, 5),
        ),
      ),
    );
  });

  test('trang chặn của wifi và server tắt đều là mất mạng', () async {
    routes['GET /v1/servers'] = (_) => (200, '<html>Đăng nhập wifi</html>');
    await expectLater(api.servers(), throwsAccount(AccountError.offline));
    await server.close(force: true);
    await expectLater(api.servers(), throwsAccount(AccountError.offline));
  });
}
