import 'dart:async';

import '../../../../core/storage/key_value_store.dart';
import '../../../gameplay/domain/balance.dart';
import '../../domain/entities/permanent_upgrade.dart';
import '../../domain/entities/player_level.dart';
import '../../domain/entities/player_progress.dart';
import '../../domain/entities/skin.dart';
import '../../domain/repositories/progress_repository.dart';

class StoredProgressRepository implements ProgressRepository {
  StoredProgressRepository(this._store) : _current = _read(_store);

  static PlayerProgress _read(KeyValueStore store) {
    final totalXp = store.readInt(_totalXp);
    return PlayerProgress(
      bestScore: store.readInt(_bestScore),
      coins: store.readInt(_coins),
      upgradeLevels: _readUpgrades(store),
      completedRuns: store.readInt(_completedRuns),
      totalXp: totalXp,
      skin: Skin.usable(
        store.readInt(_skin),
        level: PlayerLevel.fromTotalXp(totalXp).level,
      ),
      unlockedMaps: store.readInt(_unlockedMaps).clamp(1, Balance.mapCount),
    );
  }

  /// Đọc cấp của sáu nâng cấp. Máu và Sát thương nhận thêm dữ liệu cũ
  /// (`hp_level`, `damage_level`) để người chơi cũ không mất tiến trình.
  static Map<PermanentUpgradeType, int> _readUpgrades(KeyValueStore store) {
    const max = Balance.permanentMaxLevel;
    final levels = <PermanentUpgradeType, int>{};
    for (final type in PermanentUpgradeType.values) {
      var value = store.readInt(_upgradeKey(type), max: max);
      if (type == PermanentUpgradeType.hp) {
        value = value > store.readInt(_legacyHp, max: max)
            ? value
            : store.readInt(_legacyHp, max: max);
      } else if (type == PermanentUpgradeType.damage) {
        value = value > store.readInt(_legacyDamage, max: max)
            ? value
            : store.readInt(_legacyDamage, max: max);
      }
      if (value > 0) levels[type] = value;
    }
    return levels;
  }

  static String _upgradeKey(PermanentUpgradeType type) => switch (type) {
    PermanentUpgradeType.hp => 'progress.perm_hp',
    PermanentUpgradeType.damage => 'progress.perm_damage',
    PermanentUpgradeType.speed => 'progress.perm_speed',
    PermanentUpgradeType.magnet => 'progress.perm_magnet',
    PermanentUpgradeType.startingGems => 'progress.perm_start_gems',
    PermanentUpgradeType.armor => 'progress.perm_armor',
  };

  static const _bestScore = 'progress.best_score';
  static const _coins = 'progress.coins';
  static const _legacyHp = 'progress.hp_level';
  static const _legacyDamage = 'progress.damage_level';
  static const _completedRuns = 'progress.completed_runs';
  static const _totalXp = 'progress.total_xp';
  static const _skin = 'progress.skin';
  static const _unlockedMaps = 'progress.unlocked_maps';

  final KeyValueStore _store;
  final _changes = StreamController<PlayerProgress>.broadcast(sync: true);
  PlayerProgress _current;

  @override
  PlayerProgress get current => _current;

  @override
  Stream<PlayerProgress> get changes => _changes.stream;

  @override
  void save(PlayerProgress progress) {
    if (progress == _current) return;
    _current = progress;
    _store
      ..write(_bestScore, progress.bestScore)
      ..write(_coins, progress.coins)
      ..write(_completedRuns, progress.completedRuns)
      ..write(_totalXp, progress.totalXp)
      ..write(_skin, progress.skin.number)
      ..write(_unlockedMaps, progress.unlockedMaps);
    for (final type in PermanentUpgradeType.values) {
      _store.write(_upgradeKey(type), progress.levelOf(type));
    }
    _changes.add(progress);
  }

  void dispose() => unawaited(_changes.close());
}
