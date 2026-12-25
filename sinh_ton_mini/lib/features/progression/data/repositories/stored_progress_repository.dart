import 'dart:async';

import '../../../../core/storage/key_value_store.dart';
import '../../../gameplay/domain/balance.dart';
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
      hpLevel: store.readInt(_hpLevel, max: Balance.permanentMaxLevel),
      damageLevel: store.readInt(_damageLevel, max: Balance.permanentMaxLevel),
      completedRuns: store.readInt(_completedRuns),
      totalXp: totalXp,
      skin: Skin.usable(
        store.readInt(_skin),
        level: PlayerLevel.fromTotalXp(totalXp).level,
      ),
      unlockedMaps: store.readInt(_unlockedMaps).clamp(1, Balance.mapCount),
    );
  }

  static const _bestScore = 'progress.best_score';
  static const _coins = 'progress.coins';
  static const _hpLevel = 'progress.hp_level';
  static const _damageLevel = 'progress.damage_level';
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
      ..write(_hpLevel, progress.hpLevel)
      ..write(_damageLevel, progress.damageLevel)
      ..write(_completedRuns, progress.completedRuns)
      ..write(_totalXp, progress.totalXp)
      ..write(_skin, progress.skin.number)
      ..write(_unlockedMaps, progress.unlockedMaps);
    _changes.add(progress);
  }

  void dispose() => unawaited(_changes.close());
}
