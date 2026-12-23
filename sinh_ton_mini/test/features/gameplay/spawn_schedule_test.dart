import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/enemy_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/spawn_schedule.dart';

void main() {
  test('interval shrinks evenly from 1.2s to 0.5s', () {
    expect(SpawnSchedule.intervalAt(0), 1.2);
    expect(SpawnSchedule.intervalAt(90), closeTo(0.85, 1e-9));
    expect(SpawnSchedule.intervalAt(180), closeTo(0.5, 1e-9));
    expect(SpawnSchedule.intervalAt(999), closeTo(0.5, 1e-9));
  });

  test('new enemy types join at 1:00 and 2:00', () {
    expect(SpawnSchedule.typesAt(0), [EnemyType.slime]);
    expect(SpawnSchedule.typesAt(59.9), [EnemyType.slime]);
    expect(SpawnSchedule.typesAt(60), [EnemyType.slime, EnemyType.bat]);
    expect(SpawnSchedule.typesAt(119.9), [EnemyType.slime, EnemyType.bat]);
    expect(SpawnSchedule.typesAt(120), EnemyType.values);
  });

  test('spawns right away, then waits for the interval', () {
    final schedule = SpawnSchedule(Random(1));
    EnemyType? tick(double dt) => schedule.update(dt, elapsed: 0, alive: 0);
    expect(tick(0.01), EnemyType.slime);
    expect(tick(1.1), isNull);
    expect(tick(0.2), EnemyType.slime);
    schedule.reset();
    expect(tick(0.01), EnemyType.slime);
  });

  test('never exceeds the enemy cap', () {
    final schedule = SpawnSchedule(Random(1));
    EnemyType? at(int alive) => schedule.update(5, elapsed: 0, alive: alive);
    expect(at(Balance.maxEnemies), isNull);
    expect(at(Balance.maxEnemies - 1), isNotNull);
  });
}
