import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/hero_traits.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/pass/domain/entities/pass_node.dart';
import 'package:tam_quoc/features/pass/domain/entities/pass_run.dart';
import 'package:tam_quoc/features/pass/pass_di.dart';

/// Đi hết một chuyến: tránh trận khó khi yếu máu, nghỉ khi cần, thay người gục.
int travelPass(ProviderContainer game) {
  final pass = game.read(passControllerProvider)..start();
  PassRun run() => game.read(passRunProvider)!;
  void lineUp() {
    final fit = [
      for (final hero in game.read(passTroopsProvider))
        if (run().healthOf(hero.id) > 0)
          (hero, hero.power * (0.45 + 0.55 * run().healthOf(hero.id))),
    ]..sort((a, b) => b.$2.compareTo(a.$2));
    game
        .read(lineupControllerProvider)
        .save(
          LineupKind.pass,
          const Lineup().fill([for (final (hero, _) in fit) hero.profile]),
        );
  }

  double health() {
    final team = game.read(squadProvider(LineupKind.pass)).heroes.values;
    return team.fold(0.0, (sum, it) => sum + run().healthOf(it.id)) / 5;
  }

  void pickBuff() {
    if (run().offer.isEmpty) return;
    final buffs = game.read(passRulesProvider).buffs;
    final team = game.read(squadProvider(LineupKind.pass)).heroes.values;
    int worth(String id) {
      final buff = buffs[id]!;
      final fits = buff.id.startsWith('co_')
          ? team
                .where(
                  (it) => switch (buff.id) {
                    'co_thuc' => it.profile.faction == Faction.shu,
                    'co_nguy' => it.profile.faction == Faction.wei,
                    'co_ngo' => it.profile.faction == Faction.wu,
                    _ => it.profile.faction.index >= Faction.divine.index,
                  },
                )
                .length
          : 3;
      return buff.tier.index * 3 + fits;
    }

    final best = [...run().offer]..sort((a, b) => worth(b) - worth(a));
    pass.takeBuff(best.first);
  }

  // Thua thì đổi đội đánh lại, tới khi không còn ai hoặc quá tay.
  for (var losses = 0; !run().isOver && losses < 4;) {
    lineUp();
    final layer = game.read(passMapProvider)[run().path.length];
    final isHurt = health() < 0.6;
    int taste(int index) => switch (layer[index].kind) {
      NodeKind.rest => isHurt ? 9 : 1,
      NodeKind.elite => isHurt ? 0 : 6,
      NodeKind.event => 5,
      NodeKind.battle => isHurt ? 2 : 5,
      NodeKind.merchant => 3,
      NodeKind.boss => 9,
    };
    final index =
        (game.read(passChoicesProvider).toList()
              ..sort((a, b) => taste(b) - taste(a)))
            .first;
    switch (layer[index].kind) {
      case NodeKind.rest:
        final fallen = run().fallen;
        pass.rest(
          index,
          reviveId: fallen.isNotEmpty && health() > 0.8 ? fallen.first : null,
        );
      case NodeKind.merchant:
        final wallet = game.read(walletProvider)[GameResource.merit];
        if (isHurt && wallet >= 40) pass.buyGood(index, 0);
        if (wallet >= 100) pass.buyGood(index, 2);
        pickBuff();
        pass.leave(index);
      case NodeKind.event:
        final options = game.read(passEventProvider(index)).options;
        if (!pass.choose(index, options[isHurt ? 1 : 0].effect)) {
          pass.choose(index, options[1].effect);
        }
        pickBuff();
      case NodeKind.battle when pass.skipBattle(index):
        break;
      case NodeKind.battle || NodeKind.elite || NodeKind.boss:
        final mission = pass.mission(index)!;
        final report = BattleEngine.run(
          allies: mission.ally.members,
          enemies: mission.enemy.members,
          seed: mission.seed!,
          rules: mission.rules,
        );
        mission.settle(report);
        if (!report.isWin) losses++;
        if (!run().isOver) pickBuff();
    }
  }
  return run().steps;
}
