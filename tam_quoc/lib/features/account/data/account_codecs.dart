import 'dart:convert';

import '../../../core/utils/json_reader.dart';
import '../domain/entities/character.dart';
import '../domain/entities/device_accounts.dart';
import '../domain/entities/game_server.dart';
import '../domain/entities/save_clash.dart';
import '../domain/entities/user.dart';

/// Map rỗng khi chưa có hoặc hỏng.
Map<String, Object?> decodeObject(Object? raw) {
  if (raw is! String) return const {};
  try {
    final json = jsonDecode(raw);
    return json is Map<String, Object?> ? json : const {};
  } on FormatException {
    return const {};
  }
}

DateTime _time(Map<String, Object?> json, String key) =>
    DateTime.fromMillisecondsSinceEpoch(json.readInt(key));

String encodeDevice(DeviceAccounts device) => jsonEncode({
  'accounts': [
    for (final it in device.accounts)
      {
        'key': it.key,
        'secret': it.secret,
        if (it.user case final user?) 'user': encodeUser(user),
        'server': ?it.lastServerId,
        'marks': {
          for (final MapEntry(:key, :value) in it.marks.entries)
            key: {
              'revision': value.revision,
              'digest': value.digest,
              'time': value.time.millisecondsSinceEpoch,
            },
        },
      },
  ],
  'active': ?device.activeKey,
  'adopted': device.hasAdopted,
});

DeviceAccounts decodeDevice(Object? raw) {
  final json = decodeObject(raw);
  return DeviceAccounts(
    accounts: [
      for (final it in json.readList<Map<String, Object?>>('accounts'))
        ?_decodeAccount(it),
    ],
    activeKey: json.readString('active'),
    hasAdopted: json.readBool('adopted', fallback: false),
  );
}

LocalAccount? _decodeAccount(Map<String, Object?> json) {
  final key = json.readString('key');
  final secret = json.readString('secret');
  if (key == null || secret == null) return null;
  final marks = json.readObject('marks');
  return LocalAccount(
    key: key,
    secret: secret,
    user: decodeUser(json.readObject('user')),
    lastServerId: json.readString('server'),
    marks: {
      for (final serverId in marks.keys)
        serverId: (
          revision: marks.readObject(serverId).readInt('revision'),
          digest: marks.readObject(serverId).readInt('digest'),
          time: _time(marks.readObject(serverId), 'time'),
        ),
    },
  );
}

Map<String, Object?> encodeUser(User user) => {
  'id': user.id,
  'code': user.publicCode,
  'identities': [
    for (final it in user.identities)
      {'kind': it.kind.name, 'linkedAt': it.linkedAt.millisecondsSinceEpoch},
  ],
};

User? decodeUser(Map<String, Object?> json) {
  final id = json.readString('id');
  if (id == null) return null;
  return User(
    id: id,
    publicCode: json.readString('code') ?? '',
    identities: [
      for (final it in json.readList<Map<String, Object?>>('identities'))
        if (it.readEnum('kind', IdentityKind.values) case final kind?)
          (kind: kind, linkedAt: _time(it, 'linkedAt')),
    ],
  );
}

String encodeServers(List<GameServer> servers) => jsonEncode({
  'servers': [
    for (final it in servers)
      {
        'id': it.id,
        'code': it.code,
        'name': it.name,
        'status': it.status.name,
        'until': ?it.maintenanceUntil?.millisecondsSinceEpoch,
      },
  ],
});

List<GameServer> decodeServers(Object? raw) => [
  for (final it in decodeObject(raw).readList<Map<String, Object?>>('servers'))
    if (it.readString('id') case final id?)
      GameServer(
        id: id,
        code: it.readString('code') ?? '',
        name: it.readString('name') ?? '',
        status: it.readEnum('status', ServerStatus.values) ?? ServerStatus.open,
        maintenanceUntil: it['until'] is int ? _time(it, 'until') : null,
      ),
];

Map<String, Object?> encodeCharacter(Character it) => {
  'name': it.name,
  'faceId': it.faceId,
  'level': it.level,
  'stage': it.stage,
  'heroes': it.heroes,
  'playedAt': it.playedAt.millisecondsSinceEpoch,
};

Character decodeCharacter(Map<String, Object?> json) => Character(
  name: json.readString('name') ?? '',
  faceId: json.readString('faceId') ?? '',
  level: json.readInt('level', fallback: 1),
  stage: json.readInt('stage'),
  heroes: json.readInt('heroes'),
  playedAt: _time(json, 'playedAt'),
);

String encodeKept(List<KeptSave> kept) => jsonEncode({
  'kept': [
    for (final it in kept)
      {
        'payload': it.payload,
        'character': encodeCharacter(it.character),
        'keptAt': it.keptAt.millisecondsSinceEpoch,
      },
  ],
});

List<KeptSave> decodeKept(Object? raw) => [
  for (final it in decodeObject(raw).readList<Map<String, Object?>>('kept'))
    if (it.readString('payload') case final payload?)
      KeptSave(
        payload: payload,
        character: decodeCharacter(it.readObject('character')),
        keptAt: _time(it, 'keptAt'),
      ),
];
