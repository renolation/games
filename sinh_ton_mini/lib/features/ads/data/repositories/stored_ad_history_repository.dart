import '../../../../core/storage/key_value_store.dart';
import '../../domain/repositories/ad_history_repository.dart';

class StoredAdHistoryRepository implements AdHistoryRepository {
  StoredAdHistoryRepository(this._store);

  static const _key = 'ads.last_interstitial_run';
  static const _never = -1;

  final KeyValueStore _store;

  @override
  int? get lastInterstitialRun {
    final value = _store.readInt(_key, fallback: _never);
    return value == _never ? null : value;
  }

  @override
  void saveInterstitialRun(int completedRuns) =>
      _store.write(_key, completedRuns);
}
