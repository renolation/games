import 'dart:convert';

import '../../../../core/storage/key_value_store.dart';
import '../../../progression/domain/entities/skin.dart';
import '../../domain/balance.dart';
import '../../domain/entities/checkpoint.dart';
import '../../domain/entities/item.dart';
import '../../domain/entities/loadout.dart';
import '../../domain/entities/run_wallet.dart';
import '../../domain/entities/stat_type.dart';
import '../../domain/entities/tier.dart';
import '../../domain/entities/upgrade_card.dart';
import '../../domain/entities/weapon.dart';
import '../../domain/repositories/checkpoint_repository.dart';

/// Lưu ván đang dở thành một chuỗi JSON trong [KeyValueStore]. Đọc hỏng hoặc
/// thiếu thì coi như không có ván nào, không bao giờ crash.
class StoredCheckpointRepository implements CheckpointRepository {
  StoredCheckpointRepository(this._store) : _current = _read(_store);

  static const _key = 'run.checkpoint';

  final KeyValueStore _store;
  Checkpoint? _current;

  @override
  Checkpoint? get current => _current;

  @override
  void save(Checkpoint checkpoint) {
    _current = checkpoint;
    _store.write(_key, jsonEncode(_toJson(checkpoint)));
  }

  @override
  void clear() {
    _current = null;
    _store.remove(_key);
  }

  static Map<String, Object> _toJson(Checkpoint cp) => {
    'map': cp.mapIndex,
    'wave': cp.wave,
    'skin': cp.skinNumber,
    'permBonus': {
      for (final e in cp.loadout.permanentBonus.entries) e.key.name: e.value,
    },
    'weapons': [
      for (final w in cp.loadout.weapons)
        {'type': w.type.name, 'tier': w.tier.index},
    ],
    'items': [
      for (final i in cp.loadout.items)
        {'type': i.type.name, 'tier': i.tier.index},
    ],
    'upgrades': [
      for (final u in cp.loadout.upgrades)
        {'stat': u.stat.name, 'tier': u.tier.index},
    ],
    'gems': cp.wallet.gems,
    'level': cp.wallet.level,
    'xp': cp.wallet.xp,
    'pending': cp.wallet.pendingUpgrades,
    'remainder': cp.wallet.gemRemainder,
    'revived': cp.usedRevive,
  };

  static Checkpoint? _read(KeyValueStore store) {
    final raw = store.readString(_key);
    if (raw == null) return null;
    try {
      return _fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } on Object {
      // Dữ liệu cũ hoặc hỏng: bỏ qua, chơi lại từ đầu bản đồ.
      return null;
    }
  }

  static Checkpoint _fromJson(Map<String, dynamic> json) {
    final mapIndex = json['map'] as int;
    final wave = json['wave'] as int;
    if (mapIndex < 0 ||
        mapIndex >= Balance.mapCount ||
        wave < 1 ||
        wave > Balance.waveCount) {
      throw const FormatException('checkpoint out of range');
    }
    final skinNumber = json['skin'] as int;
    final skin = Skin.values.firstWhere(
      (s) => s.number == skinNumber,
      orElse: () => Skin.chicken,
    );
    final weapons = [
      for (final w in json['weapons'] as List)
        Weapon(
          WeaponType.values.byName((w as Map)['type'] as String),
          Tier.values[w['tier'] as int],
        ),
    ];
    if (weapons.isEmpty) throw const FormatException('no weapons');
    final items = [
      for (final i in json['items'] as List)
        Item(
          ItemType.values.byName((i as Map)['type'] as String),
          Tier.values[i['tier'] as int],
        ),
    ];
    final upgrades = [
      for (final u in json['upgrades'] as List)
        UpgradeCard(
          StatType.values.byName((u as Map)['stat'] as String),
          Tier.values[u['tier'] as int],
        ),
    ];
    final permBonusRaw = json['permBonus'] as Map<String, dynamic>? ?? const {};
    final loadout = Loadout(
      character: Balance.characters[skin]!,
      weapons: weapons,
      items: items,
      upgrades: upgrades,
      permanentBonus: {
        for (final e in permBonusRaw.entries)
          StatType.values.byName(e.key): (e.value as num).toDouble(),
      },
    );
    final wallet = RunWallet(
      gems: json['gems'] as int,
      level: json['level'] as int,
      xp: json['xp'] as int,
      pendingUpgrades: json['pending'] as int,
      gemRemainder: json['remainder'] as int,
    );
    return Checkpoint(
      mapIndex: mapIndex,
      wave: wave,
      skinNumber: skinNumber,
      loadout: loadout,
      wallet: wallet,
      usedRevive: json['revived'] == true,
    );
  }
}
