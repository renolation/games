import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sinh_ton_mini/core/storage/key_value_store.dart';
import 'package:sinh_ton_mini/features/progression/data/repositories/stored_progress_repository.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/player_progress.dart';

class _MockStore extends Mock implements KeyValueStore {}

void main() {
  test('progress survives reopening', () {
    final store = MemoryStore();
    const progress = PlayerProgress(
      bestScore: 1800,
      coins: 240,
      hpLevel: 2,
      damageLevel: 1,
      completedRuns: 7,
    );
    StoredProgressRepository(store).save(progress);
    expect(StoredProgressRepository(store).current, progress);
  });

  test('missing, mistyped or impossible values fall back to defaults', () {
    expect(
      StoredProgressRepository(MemoryStore()).current,
      const PlayerProgress(),
    );
    final store = _MockStore();
    when(() => store.read(any())).thenReturn('oops');
    expect(StoredProgressRepository(store).current, const PlayerProgress());
    when(() => store.read(any())).thenReturn(-3);
    expect(StoredProgressRepository(store).current, const PlayerProgress());
    when(() => store.read('progress.hp_level')).thenReturn(99);
    expect(StoredProgressRepository(store).current.hpLevel, 0);
  });
}
