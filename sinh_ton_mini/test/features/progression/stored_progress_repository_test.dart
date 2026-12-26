import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sinh_ton_mini/core/storage/key_value_store.dart';
import 'package:sinh_ton_mini/features/progression/data/repositories/stored_progress_repository.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/permanent_upgrade.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/player_progress.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/skin.dart';

class _MockStore extends Mock implements KeyValueStore {}

void main() {
  test('progress survives reopening', () {
    final store = MemoryStore();
    const progress = PlayerProgress(
      bestScore: 1800,
      coins: 240,
      upgradeLevels: {
        PermanentUpgradeType.hp: 2,
        PermanentUpgradeType.damage: 1,
        PermanentUpgradeType.speed: 3,
        PermanentUpgradeType.magnet: 4,
        PermanentUpgradeType.startingGems: 5,
        PermanentUpgradeType.armor: 2,
      },
      completedRuns: 7,
      totalXp: 6100,
      skin: Skin.witch,
    );
    StoredProgressRepository(store).save(progress);
    expect(StoredProgressRepository(store).current, progress);
  });

  test(
    'unlocked maps survive reopening and clearing a map unlocks the next',
    () {
      final store = MemoryStore();
      const start = PlayerProgress(unlockedMaps: 1);
      final afterMap1 = start.clearedMap(0);
      expect(afterMap1.unlockedMaps, 2);
      StoredProgressRepository(store).save(afterMap1);
      expect(StoredProgressRepository(store).current.unlockedMaps, 2);
      // Chơi lại bản đồ đã mở không hạ số bản đồ đã mở.
      expect(afterMap1.clearedMap(0).unlockedMaps, 2);
    },
  );

  test('dữ liệu cũ (hp_level, damage_level) được chuyển sang cấp mới', () {
    final store = MemoryStore({
      'progress.best_score': 1800,
      'progress.coins': 240,
      'progress.hp_level': 2,
      'progress.damage_level': 1,
      'progress.completed_runs': 7,
    });
    final progress = StoredProgressRepository(store).current;
    expect(
      progress,
      const PlayerProgress(
        bestScore: 1800,
        coins: 240,
        upgradeLevels: {
          PermanentUpgradeType.hp: 2,
          PermanentUpgradeType.damage: 1,
        },
        completedRuns: 7,
      ),
    );
    expect(progress.playerLevel.level, 1);
  });

  test('bản đồ đã hạ trùm được tặng sao 1 và 20 xu, chỉ một lần', () {
    // Đã mở tới bản đồ 4 nghĩa là bản đồ 0..2 đã hạ trùm (3 bản đồ).
    final store = MemoryStore({
      'progress.unlocked_maps': 4,
      'progress.coins': 100,
    });
    final migrated = StoredProgressRepository(store).current;
    expect(migrated.coins, 100 + 3 * 20);
    expect(migrated.totalStars, 3);
    expect(migrated.starsMaskOf(0), 1);
    expect(migrated.starsMaskOf(2), 1);
    expect(migrated.starsMaskOf(3), 0); // bản đồ đang mở dở chưa có sao

    // Mở lại app: không tặng thêm lần nữa.
    final again = StoredProgressRepository(store).current;
    expect(again.coins, 160);
    expect(again.totalStars, 3);
  });

  test('sao đã có được giữ qua lần mở lại', () {
    final store = MemoryStore();
    final repo = StoredProgressRepository(store);
    repo.save(repo.current.earnStars(1, 7).progress);
    expect(StoredProgressRepository(store).current.starsMaskOf(1), 7);
  });

  test('an unknown, mistyped or locked saved skin becomes the chicken', () {
    Skin load(Object skin) => StoredProgressRepository(
      MemoryStore({'progress.total_xp': 400, 'progress.skin': skin}),
    ).current.skin;
    expect(load(2), Skin.ninjaCat);
    expect(load(3), Skin.chicken);
    expect(load(0), Skin.chicken);
    expect(load(11), Skin.chicken);
    expect(load('oops'), Skin.chicken);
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
    expect(
      StoredProgressRepository(store).current.levelOf(PermanentUpgradeType.hp),
      0,
    );
  });
}
