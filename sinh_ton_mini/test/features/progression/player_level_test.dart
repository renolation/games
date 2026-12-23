import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/player_level.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/player_progress.dart';

void main() {
  test('level and leftover xp come from the total', () {
    for (final (total, level, xp) in [
      (0, 1, 0),
      (399, 1, 399),
      (400, 2, 0),
      (999, 2, 599),
      (1000, 3, 0),
    ]) {
      final result = PlayerLevel.fromTotalXp(total);
      expect((result.level, result.xp), (level, xp), reason: '$total XP');
    }
  });

  test('each level needs 200 xp more than the one before', () {
    expect(PlayerLevel.fromTotalXp(0).xpNeeded, 400);
    final seventh = PlayerLevel.fromTotalXp(5400 + 700);
    expect(seventh.level, 7);
    expect(seventh.xpNeeded, 1600);
    expect(seventh.progress, 700 / 1600);
  });

  test('one run can gain several levels', () {
    final progress = const PlayerProgress(totalXp: 399)
        .withFinishedRun(score: 1401, coins: 28, completed: true);
    expect(progress.totalXp, 1800);
    expect(progress.playerLevel.level, 4);
  });
}
