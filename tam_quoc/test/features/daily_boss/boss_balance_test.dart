import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/entities/hero_traits.dart';
import 'package:tam_quoc/features/battle/data/hero_catalog_parser.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_member.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_rules.dart';
import 'package:tam_quoc/features/battle/domain/entities/hero_profile.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_stats.dart';
import 'package:tam_quoc/features/battle/domain/services/hero_growth.dart';
import 'package:tam_quoc/features/daily_boss/data/daily_boss_codecs.dart';
import 'package:tam_quoc/features/daily_boss/domain/services/boss_team.dart';

/// Đội mạnh nhất xếp bừa phải tới mốc 4-5; đổi đội đúng luật phải hơn hẳn.
///
/// Xem bảng số: `--dart-define=SHOW=true`.
void main() {
  const shows = bool.fromEnvironment('SHOW');
  final heroes = HeroCatalogParser.parse(
    File('assets/data/heroes.json').readAsStringSync(),
  );
  final rules = parseDailyBossRules(
    jsonDecode(File('assets/data/trials.json').readAsStringSync())
        as Map<String, Object?>,
  );

  /// Người chơi có [count] tướng ở cấp [level]; tướng hiếm nhiều sao hơn.
  List<BattleMember> rosterOf(int luck, int count, int level) {
    final random = Random(luck);
    final all = heroes.values.where((it) => it.rarity != Rarity.n).toList()
      ..shuffle(random);
    return [
      for (final hero in all.take(count))
        BattleMember(
          hero: hero,
          slot: 1,
          level: level - random.nextInt(3),
          stars: 1 + random.nextInt(3),
        ),
    ]..sort(
      (a, b) => HeroGrowth.statsOf(b).power - HeroGrowth.statsOf(a).power,
    );
  }

  BattleMember at(BattleMember it, int slot) =>
      BattleMember(hero: it.hero, slot: slot, level: it.level, stars: it.stars);

  for (final (day, boss) in rules.bosses.indexed) {
    test('${boss.shortName}: xếp bừa tới mốc 4-5, đúng luật hơn 30%', () {
      var plainTiers = 0.0;
      var gain = 0.0;
      var bestTier = 0.0;
      var rounds = 0.0;
      const samples = [(1, 14, 22), (2, 20, 40), (3, 30, 60), (4, 45, 90)];
      final lines = <String>[];
      for (final (luck, count, level) in samples) {
        final roster = rosterOf(luck, count, level);
        final byId = {for (final it in roster) it.hero.id: it};
        final strongest = roster.take(5).toList();
        final power = BossTeam.powerOf(strongest);
        final enemies = BossTeam.build(
          boss,
          heroes,
          health: rules.health,
          strongest: strongest,
        );
        (double, double) score(
          List<HeroProfile> team,
          FormationShape shape,
          int? opener, [
          int seeds = 4,
        ]) {
          final slots = Lineup(shape: shape).fill(team).slots;
          final members = [
            for (final MapEntry(key: slot, value: id) in slots.entries)
              at(byId[id]!, slot),
          ];
          var total = 0.0;
          var length = 0;
          for (var seed = 1; seed <= seeds; seed++) {
            final report = BattleEngine.run(
              allies: members,
              enemies: enemies,
              seed: seed * 977,
              rules: boss.rules.withAlly(
                SideRules(
                  openerSlot: opener == null
                      ? slots.keys.first
                      : slots.entries
                            .firstWhere((it) => it.value == team[opener].id)
                            .key,
                ),
              ),
            );
            total += BattleStats.netDamageTo(
              report,
              report.units.indexWhere((unit) => unit.isBoss),
            );
            length += report.rounds;
          }
          return (total / seeds, length / seeds);
        }

        final plain = [for (final it in strongest) it.hero];
        final (base, length) = score(plain, FormationShape.thunder, null, 12);
        var team = plain;
        var shape = FormationShape.thunder;
        var opener = 0;
        var best = base;
        // Người chơi đổi từng người, trận hình và người mở màn.
        for (var hasImproved = true; hasImproved;) {
          hasImproved = false;
          void tryOut(List<HeroProfile> next, FormationShape form, int first) {
            final (value, _) = score(next, form, first);
            if (value <= best * 1.01) return;
            (best, team, shape, opener) = (value, next, form, first);
            hasImproved = true;
          }

          for (final hero in roster.take(20).map((it) => it.hero)) {
            if (team.contains(hero)) continue;
            for (var i = 0; i < 5; i++) {
              tryOut([...team]..[i] = hero, shape, opener);
            }
          }
          for (final form in FormationShape.values) {
            tryOut(team, form, opener);
          }
          for (var i = 0; i < 5; i++) {
            tryOut(team, shape, i);
          }
        }
        (best, _) = score(team, shape, opener, 12);
        plainTiers += rules.tierFor(boss, base.round(), power) / samples.length;
        bestTier += rules.tierFor(boss, best.round(), power) / samples.length;
        gain += best / base / samples.length;
        rounds += length / samples.length;
        lines.add(
          '  cấp $level: ${(base / power).toStringAsFixed(2)} -> '
          '${(best / power).toStringAsFixed(2)} '
          '${team.map((it) => it.name).join(', ')}',
        );
      }
      if (shows) {
        // ignore: avoid_print
        print(
          '${boss.heroId}: mốc $plainTiers -> $bestTier, '
          'x${gain.toStringAsFixed(2)}, $rounds vòng\n${lines.join('\n')}',
        );
        return;
      }
      expect(plainTiers, inInclusiveRange(3.5, 5.5), reason: '$day');
      expect(gain, greaterThanOrEqualTo(1.3));
    });
  }
}
