import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/tower/tower_di.dart';

import '../support/fake_player.dart';

/// Người chơi giả nhiều ngày trên đúng luật và số liệu của game, không xem
/// video. Bắt lỗi "kẹt cả tuần" mà chơi thử vài phút không thấy.
///
/// Xem bảng tiến độ: `flutter test test/pacing --dart-define=DAYS=60`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const days = int.fromEnvironment('DAYS', defaultValue: 14);

  /// [hours] là giờ mở app trong ngày; [isBusy] là người chỉ đánh ải và nhận
  /// treo máy, bỏ qua các khu khác.
  Future<List<int>> live({
    required int luck,
    required List<int> hours,
    bool isBusy = false,
  }) async {
    final player = await FakePlayer.create(
      luck: luck,
      start: DateTime(2026, 5, 4, hours.first),
    );
    final game = player.game;
    final log = <int>[];
    final states = <String>[];
    final chapterDays = {for (final it in Difficulty.values) it: <int>[]};
    for (var day = 0; day < days; day++) {
      for (final hour in hours) {
        player.openAt(DateTime(2026, 5, 4 + day, hour));
        player.grow(
          keepsTeam:
              game.read(campaignProvider).normalCleared >= Stage.perChapter * 2,
        );
        if (!isBusy) player.visitTown();
        final isEarly =
            game.read(campaignProvider).normalCleared < Stage.perChapter * 2;
        player.grow(keepsTeam: !isEarly);
        player.pushStages();
        if (!isBusy) player.visitTown();
      }
      log.add(player.cleared());
      final low = game
          .read(squadProvider(LineupKind.campaign))
          .heroes
          .values
          .map((hero) => hero.owned.level)
          .reduce(min);
      states.add(
        '${day + 1}:${game.read(campaignProvider).normalCleared}/$low',
      );
      for (final MapEntry(key: difficulty, value: ends)
          in chapterDays.entries) {
        final done = game.read(campaignProvider).clearedIn(difficulty);
        while (ends.length < done ~/ Stage.perChapter) {
          ends.add(day + 1);
        }
      }
    }
    final campaign = game.read(campaignProvider);
    final levels = game
        .read(squadProvider(LineupKind.campaign))
        .heroes
        .values
        .map((hero) => hero.owned.level)
        .toList();
    printOnFailure('$log');
    if (days > 14) {
      // ignore: avoid_print
      print(
        'may rủi $luck, ${isBusy ? 'bận' : 'chăm'}: '
        'ngày:ải Thường/cấp $states\n  ngày qua từng chương ${chapterDays.values.toList()}\n  '
        '${campaign.cleared}, cấp $levels, '
        '${game.read(walletProvider)}, tháp ${game.read(towerProvider)}',
      );
    }
    return log;
  }

  /// Số ngày liền dài nhất không qua thêm ải nào.
  int longestStop(List<int> log) {
    var longest = 0;
    var current = 0;
    for (var day = 1; day < log.length; day++) {
      current = log[day] == log[day - 1] ? current + 1 : 0;
      if (current > longest) longest = current;
    }
    return longest;
  }

  for (var luck = 1; luck <= 3; luck++) {
    test('chơi đều mỗi ngày thì không kẹt, may rủi $luck', () async {
      final log = await live(luck: luck, hours: const [8, 12, 18, 22]);
      expect(log.first, greaterThanOrEqualTo(10), reason: '$log');
      expect(
        longestStop(log),
        lessThanOrEqualTo(days > 30 ? 10 : 3),
        reason: '$log',
      );
    });

    test('chỉ vào hai lần, bỏ việc phụ vẫn tiến được, $luck', () async {
      final log = await live(luck: luck, hours: const [8, 21], isBusy: true);
      expect(log.first, greaterThanOrEqualTo(6), reason: '$log');
      expect(longestStop(log), lessThanOrEqualTo(4), reason: '$log');
    });
  }
}
