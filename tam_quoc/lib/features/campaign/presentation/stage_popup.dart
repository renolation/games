import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_popup.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../../battle/battle_di.dart';
import '../../battle/domain/entities/hero_profile.dart';
import '../../battle/domain/entities/lineup.dart';
import '../../heroes/heroes_di.dart';
import '../../inventory/inventory_di.dart';
import '../campaign_di.dart';
import '../domain/entities/stage.dart';
import '../domain/services/stage_enemies.dart';

/// Thông tin ải: hai đội, thưởng, rồi xếp trận hoặc vào đánh.
Future<void> showStagePopup(BuildContext context, Stage stage) =>
    showGamePopup<void>(
      context,
      title: AppStrings.stage(stage.label),
      builder: (_) => _StageDetails(stage),
      actions: (context) => [
        GameButton(
          AppStrings.formation,
          style: GameButtonStyle.teal,
          width: 140,
          onPressed: () =>
              unawaited(Navigator.pushNamed(context, AppRoutes.formation)),
        ),
        CoachTarget('stage.fight', child: _ChallengeButton(stage)),
      ],
    );

class _ChallengeButton extends ConsumerWidget {
  const _ChallengeButton(this.stage);

  final Stage stage;

  @override
  Widget build(BuildContext context, WidgetRef ref) => GameButton(
    AppStrings.challengeButton,
    width: 160,
    onPressed: () {
      if (ref.read(squadProvider(LineupKind.campaign)).isEmpty) {
        return showGameToast(context, AppStrings.teamEmpty);
      }
      final mission = ref.read(campaignControllerProvider).missionFor(stage);
      unawaited(
        Navigator.pushReplacementNamed(
          context,
          mission.storyChapter == null ? AppRoutes.battle : AppRoutes.bossTalk,
          arguments: mission,
        ),
      );
    },
  );
}

class _StageDetails extends ConsumerWidget {
  const _StageDetails(this.stage);

  final Stage stage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heroes = ref.watch(heroesProvider);
    final squad = ref.watch(squadProvider(LineupKind.campaign));
    final enemy = ref.watch(campaignControllerProvider).enemySide(stage);
    final rules = ref.watch(idleRulesProvider);
    final weight = rules.stageWeight[stage.difficulty]!;
    final muted = AppTextStyles.body.copyWith(color: AppColors.textMuted);
    return Column(
      children: [
        Text(
          stage.name,
          textAlign: TextAlign.center,
          style: AppTextStyles.display(24),
        ),
        Text(_hint(heroes), textAlign: TextAlign.center, style: muted),
        const SizedBox(height: 10),
        _FormationPreview(
          allies: {
            for (final MapEntry(key: slot, value: hero) in squad.heroes.entries)
              slot: hero.profile,
          },
          enemies: {
            for (final enemy in stage.enemies)
              enemy.slot: heroes[enemy.heroId]!,
          },
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              AppStrings.allyPower(formatThousands(squad.power)),
              style: AppTextStyles.body.copyWith(
                fontSize: 17,
                color: AppColors.good,
              ),
            ),
            Text(
              AppStrings.enemyPower(formatThousands(enemy.power)),
              style: AppTextStyles.body.copyWith(
                fontSize: 17,
                color: AppColors.red,
              ),
            ),
          ],
        ),
        for (final passive
            in stage.isBoss
                ? StageEnemies.bossPassives(stage.difficulty)
                : const <Never>[])
          Text(passive.name, style: muted),
        const SizedBox(height: 8),
        Text(AppStrings.firstReward, style: AppTextStyles.display(20)),
        const SizedBox(height: 6),
        RewardTiles(ref.watch(rewardTilesProvider)(stage.reward), size: 52),
        const SizedBox(height: 8),
        Text(
          AppStrings.idleGain(
            formatDecimal(rules.goldPerMinute.perStage * weight),
            formatDecimal(rules.expPerMinute.perStage * weight),
          ),
          textAlign: TextAlign.center,
          style: muted,
        ),
      ],
    );
  }

  String _hint(Map<String, HeroProfile> heroes) {
    if (heroes[stage.bossId] case final boss?) {
      return AppStrings.bossHint(boss.name, boss.ultimate.name);
    }
    final healer = stage.enemies
        .map((enemy) => heroes[enemy.heroId]!)
        .where((hero) => hero.ultimate.heal > 0)
        .firstOrNull;
    return healer == null
        ? AppStrings.enemyHint(stage.enemies.length, stage.enemies.first.level)
        : AppStrings.healerHint(healer.name);
  }
}

/// Hai đội nhìn từ trên xuống, hàng trước của hai bên đứng gần nhau.
class _FormationPreview extends StatelessWidget {
  const _FormationPreview({required this.allies, required this.enemies});

  final Map<int, HeroProfile> allies;
  final Map<int, HeroProfile> enemies;

  static const _face = 40.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final column = (box.maxWidth - 8) / 6.4;
      Widget face(int slot, HeroProfile hero, {required bool isEnemy}) {
        final row = (slot - 1) ~/ 3;
        final center = isEnemy
            ? box.maxWidth - 4 - column * (2.5 - row)
            : 4 + column * (2.5 - row);
        return Positioned(
          left: center - _face / 2,
          top: 10 + (slot - 1) % 3 * 50,
          child: HeroFace(hero.id, hero.role, hero.faction, size: _face),
        );
      }

      return Container(
        height: 164,
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.ink, width: 2),
          gradient: const LinearGradient(
            colors: [Color(0xFFCFC19A), Color(0xFFD9A98E)],
            stops: [0.49, 0.51],
          ),
        ),
        child: Stack(
          children: [
            for (final MapEntry(key: slot, value: hero) in allies.entries)
              face(slot, hero, isEnemy: false),
            for (final MapEntry(key: slot, value: hero) in enemies.entries)
              face(slot, hero, isEnemy: true),
          ],
        ),
      );
    },
  );
}
