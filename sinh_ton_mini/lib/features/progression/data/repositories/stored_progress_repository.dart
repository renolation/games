import 'dart:async';

import '../../../../core/storage/key_value_store.dart';
import '../../../gameplay/domain/balance.dart';
import '../../domain/entities/player_progress.dart';
import '../../domain/repositories/progress_repository.dart';

class StoredProgressRepository implements ProgressRepository {
  StoredProgressRepository(this._store)
    : _current = PlayerProgress(
        bestScore: _store.readInt(_bestScore),
        coins: _store.readInt(_coins),
        hpLevel: _store.readInt(_hpLevel, max: Balance.permanentMaxLevel),
        damageLevel: _store.readInt(
          _damageLevel,
          max: Balance.permanentMaxLevel,
        ),
        completedRuns: _store.readInt(_completedRuns),
      );

  static const _bestScore = 'progress.best_score';
  static const _coins = 'progress.coins';
  static const _hpLevel = 'progress.hp_level';
  static const _damageLevel = 'progress.damage_level';
  static const _completedRuns = 'progress.completed_runs';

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
      ..write(_completedRuns, progress.completedRuns);
    _changes.add(progress);
  }

  void dispose() => unawaited(_changes.close());
}
