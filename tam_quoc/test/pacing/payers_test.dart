import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';

import '../support/fake_player.dart';

/// So người không nạp với người nạp, cùng vận may và cùng giờ chơi. Người
/// không nạp phải đi được gần bằng, người nạp chỉ nhanh hơn.
///
/// Xem bảng: `flutter test test/pacing/payers_test.dart --dart-define=DAYS=14`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const days = int.fromEnvironment('DAYS', defaultValue: 7);
  const players = {
    'không nạp': <String>[],
    'Thẻ Tháng': ['card_month'],
    'nạp 249.000đ': ['jade_249'],
  };

  Future<List<int>> live(int luck, List<String> products) async {
    final player = await FakePlayer.create(
      luck: luck,
      start: DateTime(2026, 5, 4, 8),
      hasStore: true,
    );
    final campaign = campaignProvider;
    final log = <int>[];
    for (var day = 0; day < days; day++) {
      for (final hour in const [8, 12, 18, 22]) {
        player.openAt(DateTime(2026, 5, 4 + day, hour));
        await player.visitStore(day == 0 && hour == 8 ? products : const []);
        final isEarly =
            player.game.read(campaign).normalCleared < Stage.perChapter * 2;
        player
          ..grow(keepsTeam: !isEarly)
          ..visitTown()
          ..grow(keepsTeam: !isEarly)
          ..pushStages()
          ..visitTown();
      }
      log.add(player.game.read(campaign).normalCleared);
    }
    return log;
  }

  test('không nạp vẫn theo kịp, nạp chỉ nhanh hơn', () async {
    final totals = <String, int>{};
    for (final MapEntry(key: name, value: products) in players.entries) {
      for (var luck = 1; luck <= 3; luck++) {
        final log = await live(luck, products);
        totals[name] = (totals[name] ?? 0) + log.last;
        // ignore: avoid_print
        if (days > 7) print('$name, may rủi $luck: $log');
      }
    }
    final free = totals['không nạp']!;
    for (final total in totals.values) {
      expect(total, lessThan(free * 1.6), reason: '$totals');
    }
    expect(free, greaterThan(3 * 45), reason: '$totals');
  }, timeout: const Timeout(Duration(minutes: 5)));
}
