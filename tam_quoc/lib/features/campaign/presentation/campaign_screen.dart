import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/entities/game_feature.dart';
import '../../../core/entities/reward.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/goal_strip.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/home_tab_bar.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/player_header.dart';
import '../../../core/widgets/round_icon_button.dart';
import '../../battle/battle_di.dart';
import '../../battle/domain/entities/hero_profile.dart';
import '../../battle/domain/entities/lineup.dart';
import '../../heroes/heroes_di.dart';
import '../../profile/profile_di.dart';
import '../campaign_di.dart';
import '../domain/entities/campaign_progress.dart';
import '../domain/entities/stage.dart';
import 'stage_popup.dart';
import 'widgets/idle_banner.dart';
import 'widgets/map_scene.dart';
import 'widgets/war_drum.dart';

/// Chinh Chiến: bản đồ chương đang đánh và trống Khiêu Chiến.
class CampaignScreen extends ConsumerWidget {
  const CampaignScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(campaignProvider);
    final next = ref.watch(nextStageProvider);
    final cleared = progress.clearedIn(progress.difficulty);
    // Hết ải đánh được thì vẫn đứng ở ải cuối đã qua.
    final chapter = Stage.chapterOf(next?.number ?? cleared);
    final map = ref.watch(campaignMapProvider);

    final prize = next == null
        ? null
        : _prizeOf(
            map.chapterStages(progress.difficulty, chapter).last,
            ref.watch(heroesProvider),
          );

    void open() {
      if (next == null) {
        return showGameToast(context, AppStrings.campaignDone);
      }
      unawaited(showStagePopup(context, next));
    }

    void go(String route) => unawaited(Navigator.pushNamed(context, route));

    return GameScaffold(
      background: GameBackground.mountain,
      header: PlayerHeader(ref.watch(playerSummaryProvider)),
      bottom: const HomeTabBar(),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              children: [
                Positioned.fill(
                  child: _Road(
                    chapter: chapter,
                    cleared: cleared - (chapter - 1) * Stage.perChapter,
                    label: next?.label,
                    onTap: open,
                  ),
                ),
                if (prize != null)
                  Positioned(
                    left: 70,
                    right: 70,
                    top: 14,
                    child: Center(child: _PrizeTag(prize)),
                  ),
                Positioned(
                  left: 4,
                  top: 8,
                  child: RoundIconButton(
                    icon: GameIcon.scroll,
                    label: AppStrings.milestonesIcon,
                    hasNews: ref.watch(hasMilestoneRewardProvider),
                    onPressed: () => go(AppRoutes.milestones),
                  ),
                ),
                Positioned(
                  right: 4,
                  top: 8,
                  child: CoachTarget(
                    'map.difficulty',
                    child: RoundIconButton(
                      icon: GameIcon.swords,
                      label: AppStrings.difficultyLabel,
                      onPressed: () => go(AppRoutes.chapters),
                    ),
                  ),
                ),
              ],
            ),
          ),
          _Desk(
            difficulty: progress.difficulty,
            chapterName: map.chapters[chapter - 1],
            label: next?.label ?? Stage.labelOf(cleared),
            onChapters: () => go(AppRoutes.chapters),
            onChallenge: open,
          ),
          if (next != null) GoalStrip(AppStrings.goalStage(next.label), '0/1'),
        ],
      ),
    );
  }
}

/// Thứ mới nhận được khi hạ trùm chương, báo trước trên bản đồ.
String? _prizeOf(Stage boss, Map<String, HeroProfile> heroes) {
  final reward = boss.reward;
  if (reward.heroes.firstOrNull case final id?) {
    return AppStrings.prizeHero(heroes[id]!.name);
  }
  if (reward.shards.entries.firstOrNull case final shards?) {
    return AppStrings.prizeShards(shards.value, heroes[shards.key]!.name);
  }
  if (reward.items[ItemKind.ssrShard] case final count?) {
    return AppStrings.prizeSsr(count);
  }
  if (boss.difficulty != Difficulty.normal) return null;
  if (boss.number == CampaignProgress.highLevelStage) {
    return AppStrings.prizeLevelCap;
  }
  final opened = GameFeature.values
      .where((feature) => feature.unlockStage == boss.number)
      .firstOrNull;
  return switch (opened) {
    GameFeature.dailyBoss => AppStrings.prizeOpens(AppStrings.trials),
    GameFeature.pass => AppStrings.prizeOpens(AppStrings.pass),
    _ => null,
  };
}

class _PrizeTag extends StatelessWidget {
  const _PrizeTag(this.prize);

  final String prize;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(8, 3, 12, 3),
    decoration: BoxDecoration(
      color: AppColors.textBacking,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const GameIconView(GameIcon.chest, size: 20),
        const SizedBox(width: 6),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              AppStrings.chapterPrize(prize),
              style: AppTextStyles.body.copyWith(
                color: AppColors.textOnDark,
                fontSize: 15,
                height: 1.2,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _Road extends ConsumerWidget {
  const _Road({
    required this.chapter,
    required this.cleared,
    required this.label,
    required this.onTap,
  });

  final int chapter;
  final int cleared;

  /// Ải đang đứng; null khi đã qua hết.
  final String? label;
  final VoidCallback onTap;

  static const _heroHeight = 74.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final leader = ref
        .watch(squadProvider(LineupKind.campaign))
        .heroes
        .values
        .firstOrNull;
    final label = this.label;
    return LayoutBuilder(
      builder: (context, box) {
        final spot = MapScene.path[cleared.clamp(0, Stage.perChapter - 1)];
        final x = (spot.dx / MapScene.size.width * box.maxWidth).clamp(
          44.0,
          box.maxWidth - 50,
        );
        final y = spot.dy / MapScene.size.height * box.maxHeight;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: MapScene(chapter: chapter, cleared: cleared),
            ),
            if (label != null)
              Positioned(
                left: x - 44,
                // Ải đầu chương nằm sát đáy, kéo lên để nhãn không bị cắt.
                top: (y - _heroHeight).clamp(
                  0.0,
                  box.maxHeight - _heroHeight - 30,
                ),
                width: 88,
                child: GameTap(
                  onTap: onTap,
                  label: AppStrings.challengeStage(label),
                  child: Column(
                    children: [
                      SizedBox(
                        height: _heroHeight,
                        child: leader == null
                            ? null
                            : HeroFigure(leader.id, leader.profile.role),
                      ),
                      _StageTag(label),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _StageTag extends StatelessWidget {
  const _StageTag(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 1),
    decoration: BoxDecoration(
      color: AppColors.deepTeal,
      borderRadius: BorderRadius.circular(13),
      border: Border.all(color: AppColors.gold, width: 2),
    ),
    child: Text(
      label,
      style: AppTextStyles.body.copyWith(
        color: AppColors.textOnDark,
        fontSize: 17,
        height: 1.2,
      ),
    ),
  );
}

/// Nửa dưới: bảng tên chương, tướng dẫn đầu và trống trận.
class _Desk extends ConsumerWidget {
  const _Desk({
    required this.difficulty,
    required this.chapterName,
    required this.label,
    required this.onChapters,
    required this.onChallenge,
  });

  final Difficulty difficulty;
  final String chapterName;
  final String label;
  final VoidCallback onChapters;
  final VoidCallback onChallenge;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final squad = ref.watch(squadProvider(LineupKind.campaign));
    final leader = squad.heroes.values.firstOrNull;
    return Container(
      height: 280,
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/backgrounds/hall.jpg'),
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
        ),
        border: Border(top: BorderSide(color: AppColors.gold, width: 3)),
      ),
      child: Stack(
        children: [
          const Positioned(
            left: 18,
            top: 8,
            child: CoachTarget('map.idle', child: IdleBanner()),
          ),
          Positioned(
            left: 108,
            top: 20,
            width: 198,
            height: 96,
            child: GameTap(
              onTap: onChapters,
              label: '$chapterName, $label',
              child: _ChapterScroll(name: chapterName, label: label),
            ),
          ),
          Positioned(
            left: 165,
            top: 8,
            width: 84,
            child: IgnorePointer(child: _DifficultyTag(difficulty)),
          ),
          if (leader != null)
            Positioned(
              left: 66,
              bottom: 34,
              width: 132,
              height: 122,
              child: HeroFigure(leader.id, leader.profile.role),
            ),
          const Positioned(
            left: 56,
            bottom: 2,
            child: CustomPaint(size: Size(152, 56), painter: _DeskPainter()),
          ),
          Positioned(
            right: 12,
            bottom: 2,
            child: CoachTarget(
              'map.drum',
              child: WarDrum(
                onTap: onChallenge,
                label: AppStrings.challengeStage(label),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DifficultyTag extends StatelessWidget {
  const _DifficultyTag(this.difficulty);

  final Difficulty difficulty;

  @override
  Widget build(BuildContext context) => Container(
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: const Color(0xFF7D2A20),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.gold, width: 1.5),
    ),
    child: Text(
      AppStrings.difficulty(difficulty),
      style: AppTextStyles.body.copyWith(
        color: AppColors.textOnDark,
        fontSize: 15,
        height: 1.35,
      ),
    ),
  );
}

class _ChapterScroll extends StatelessWidget {
  const _ChapterScroll({required this.name, required this.label});

  final String name;
  final String label;

  @override
  Widget build(BuildContext context) {
    final rod = Container(
      width: 12,
      decoration: BoxDecoration(
        color: const Color(0xFF6D2820),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.ink, width: 2),
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        rod,
        Expanded(
          child: PaperPanel(
            padding: const EdgeInsets.fromLTRB(8, 10, 8, 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                FittedBox(child: Text(name, style: AppTextStyles.display(20))),
                Text(
                  label,
                  style: AppTextStyles.display(
                    32,
                    color: AppColors.red,
                  ).copyWith(height: 1.1),
                ),
              ],
            ),
          ),
        ),
        rod,
      ],
    );
  }
}

class _DeskPainter extends CustomPainter {
  const _DeskPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    final top = Path()
      ..moveTo(4, 12)
      ..lineTo(148, 12)
      ..lineTo(142, 24)
      ..lineTo(10, 24)
      ..close();
    const body = Rect.fromLTWH(14, 24, 124, 28);
    const paper = Rect.fromLTWH(22, 4, 44, 9);
    canvas
      ..drawRect(body, Paint()..color = const Color(0xFF6B4327))
      ..drawRect(body, line)
      ..drawRect(
        const Rect.fromLTWH(26, 31, 100, 14),
        Paint()
          ..color = AppColors.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      )
      ..drawPath(top, Paint()..color = const Color(0xFF8A5A32))
      ..drawPath(top, line)
      ..drawRect(paper, Paint()..color = AppColors.paper)
      ..drawRect(paper, line);
  }

  @override
  bool shouldRepaint(_DeskPainter oldDelegate) => false;
}
