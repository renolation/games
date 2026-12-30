import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/hero_traits.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/recruit/recruit_di.dart';

import '../support/fake_player.dart';

/// So người không nạp với người nạp, cùng vận may và cùng giờ chơi. Người
/// không nạp phải đi được gần bằng, người nạp chỉ nhanh hơn.
///
/// Xem bảng: `flutter test test/pacing/payers_test.dart --dart-define=DAYS=30`,
/// thêm `LUCK=1,2` và `PLAN` (số thứ tự mức nạp) để chạy riêng vài người.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const days = int.fromEnvironment('DAYS', defaultValue: 7);
  const players = {
    'không nạp': <String>[],
    'Thẻ Tháng': ['card_month'],
    'nạp 249.000đ': ['jade_249'],
  };
  const onlyLucks = String.fromEnvironment('LUCK');
  final lucks = [
    for (final it in (onlyLucks.isEmpty ? '1,2,3' : onlyLucks).split(','))
      int.parse(it),
  ];
  const onlyPlan = int.fromEnvironment('PLAN', defaultValue: -1);

  Map<String, Object> snapshot(FakePlayer player, int day) {
    final game = player.game;
    final profiles = game.read(heroesProvider);
    final squad = game.read(squadProvider(LineupKind.campaign));
    final ssr = [
      for (final MapEntry(key: id, value: hero)
          in game.read(rosterProvider).heroes.entries)
        if (profiles[id]!.rarity == Rarity.ssr) hero,
    ];
    final wallet = game.read(walletProvider);
    return {
      'day': day,
      'cleared': game.read(campaignProvider).normalCleared,
      'power': squad.power,
      'ssr': ssr.length,
      'draws': game.read(recruitProvider).total,
      'team': [
        for (final hero in squad.heroes.values)
          '${hero.profile.rarity.name}${hero.owned.stars}*${hero.owned.level}',
      ],
      'jade': wallet[GameResource.jade],
      'orders': wallet[GameResource.recruitOrder],
    };
  }

  Future<List<int>> live(int luck, List<String> products) async {
    final player = await FakePlayer.create(
      luck: luck,
      start: DateTime(2026, 5, 4, 8),
      hasStore: true,
      isWise: true,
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
      if (const [7, 14, 30].contains(day + 1)) {
        if (days > 7) {
          // ignore: avoid_print
          print('ROW $luck ${jsonEncode(snapshot(player, day + 1))}');
        }
      }
    }
    return log;
  }

  test('không nạp vẫn theo kịp, nạp chỉ nhanh hơn', () async {
    final totals = <String, int>{};
    for (final (plan, MapEntry(key: name, value: products))
        in players.entries.indexed) {
      if (onlyPlan >= 0 && plan != onlyPlan) continue;
      for (final luck in lucks) {
        final log = await live(luck, products);
        totals[name] = (totals[name] ?? 0) + log.last;
        // ignore: avoid_print
        if (days > 7) print('LOG $plan $luck ${jsonEncode(log)}');
      }
    }
    if (onlyLucks.isNotEmpty || onlyPlan >= 0) return;
    final free = totals['không nạp']!;
    for (final total in totals.values) {
      expect(total, lessThan(free * 1.6), reason: '$totals');
    }
    expect(free, greaterThan(3 * 45), reason: '$totals');
  }, timeout: const Timeout(Duration(minutes: 30)));
}
