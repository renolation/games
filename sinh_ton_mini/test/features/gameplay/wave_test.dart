import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/enemy_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/wave.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/wave_spawner.dart';

void main() {
  const slime = EnemyType.slime;
  const bat = EnemyType.bat;
  const giant = EnemyType.giant;
  final waves = [for (var n = 1; n <= Balance.waveCount; n++) Wave(n)];

  test('the ten waves have the documented lengths', () {
    expect(
      [for (final wave in waves) wave.seconds],
      [20, 25, 30, 35, 40, 45, 45, 50, 50, 60],
    );
  });

  test('enemy types join at waves 4 and 6; the boss brings only slimes', () {
    expect(const Wave(3).enemyTypes, [slime]);
    expect(const Wave(4).enemyTypes, [slime, bat]);
    expect(const Wave(5).enemyTypes, [slime, bat]);
    expect(const Wave(6).enemyTypes, [slime, bat, giant]);
    expect(const Wave(9).enemyTypes, [slime, bat, giant]);
    expect(const Wave(10).enemyTypes, [slime]);
  });

  test('each type shoots only from its own wave', () {
    for (final (type, from) in [(slime, 3), (bat, 5), (giant, 7)]) {
      expect(Wave(from - 1).canShoot(type), isFalse);
      expect(Wave(from).canShoot(type), isTrue);
    }
  });

  test('enemies grow by 20% health and 8% damage per wave', () {
    expect(const Wave(1).enemyHp(slime), 20);
    expect(const Wave(2).enemyHp(slime), closeTo(24, 1e-9));
    expect(const Wave(9).enemyHp(giant), closeTo(208, 1e-9));
    expect(const Wave(1).enemyTouchDamage(slime), 10);
    expect(const Wave(6).enemyTouchDamage(slime), closeTo(14, 1e-9));
    expect(const Wave(6).enemyShotDamage(bat), closeTo(7, 1e-9));
  });

  test('no map means map 1 factors and boss health', () {
    expect(const Wave(1).bossHp, Balance.boss.hp.round());
    expect(const Wave(10).bossHp, Balance.boss.hp.round());
    expect(const Wave(1).enemyHp(slime), 20);
  });

  test('a map scales enemy health, damage and boss health', () {
    final map3 = Balance.adventureMaps[2]; // ×1,2 máu, ×1,16 sát thương.
    final wave = Wave(1, map: map3);
    expect(wave.enemyHp(slime), closeTo(20 * 1.2, 1e-9));
    expect(wave.enemyTouchDamage(slime), closeTo(10 * 1.16, 1e-9));
    // Hệ số bản đồ chồng lên mức tăng theo đợt.
    expect(Wave(2, map: map3).enemyHp(slime), closeTo(20 * 1.2 * 1.2, 1e-9));
    expect(wave.bossHp, 6000);
  });

  test('a map adds its special enemy from wave 3', () {
    final map2 = Balance.adventureMaps[1]; // Sầu Riêng Nổ.
    expect(
      Wave(2, map: map2).enemyTypes,
      isNot(contains(EnemyType.durianBomb)),
    );
    expect(Wave(3, map: map2).enemyTypes, contains(EnemyType.durianBomb));
    // Bản đồ 1 không có quái riêng.
    final map1 = Balance.adventureMaps[0];
    expect(
      Wave(3, map: map1).enemyTypes,
      everyElement(isNot(EnemyType.durianBomb)),
    );
  });

  test('only the poison jelly among the specials shoots, from wave 3', () {
    expect(const Wave(3).canShoot(EnemyType.poisonJelly), isTrue);
    expect(const Wave(2).canShoot(EnemyType.poisonJelly), isFalse);
    expect(const Wave(10).canShoot(EnemyType.durianBomb), isFalse);
    expect(const Wave(10).canShoot(EnemyType.crazyBike), isFalse);
  });

  test('a special enemy scales with the wave growth and the map factors', () {
    final map4 = Balance.adventureMaps[3]; // ×1,3 máu.
    final base = Balance.enemies[EnemyType.poisonJelly]!.hp;
    // Màn 3: tăng theo đợt ×1,4, rồi hệ số bản đồ ×1,3.
    expect(
      Wave(3, map: map4).enemyHp(EnemyType.poisonJelly),
      closeTo(base * 1.4 * 1.3, 1e-9),
    );
  });

  test('spawn interval shrinks from 1.2s to 0.5s at wave 9, 2s with boss', () {
    expect(const Wave(1).spawnInterval, 1.2);
    expect(const Wave(5).spawnInterval, closeTo(0.85, 1e-9));
    expect(const Wave(9).spawnInterval, closeTo(0.5, 1e-9));
    expect(const Wave(10).spawnInterval, 2);
  });

  test('a normal wave is cleared when time runs out', () {
    expect(const Wave(1).outcome(elapsed: 19.9), WaveOutcome.ongoing);
    expect(const Wave(1).outcome(elapsed: 20), WaveOutcome.cleared);
  });

  test('the boss wave is won only by killing the boss', () {
    const boss = Wave(10);
    WaveOutcome at(double elapsed, {required bool dead}) =>
        boss.outcome(elapsed: elapsed, bossDefeated: dead);
    expect(at(59.9, dead: false), WaveOutcome.ongoing);
    expect(at(60, dead: false), WaveOutcome.lost);
    expect(at(10, dead: true), WaveOutcome.won);
    expect(at(60, dead: true), WaveOutcome.won);
  });

  test('the spawner follows the wave interval and the enemy cap', () {
    final spawner = WaveSpawner(Random(1));
    EnemyType? tick(double dt, {int alive = 0}) =>
        spawner.update(dt, wave: const Wave(1), alive: alive);
    expect(tick(0.01), slime);
    expect(tick(1.1), isNull);
    expect(tick(0.2), slime);
    expect(tick(5, alive: Balance.maxEnemies), isNull);
    expect(tick(5, alive: Balance.maxEnemies - 1), slime);
    spawner.reset();
    expect(tick(0.01), slime);
  });
}
