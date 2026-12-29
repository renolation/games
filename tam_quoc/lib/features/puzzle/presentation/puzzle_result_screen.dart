import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../../../core/widgets/ribbon_banner.dart';
import '../../../core/widgets/star_row.dart';
import '../../inventory/inventory_di.dart';
import '../puzzle_di.dart';
import 'widgets/puzzle_stars.dart';

class PuzzleResultScreen extends ConsumerWidget {
  const PuzzleResultScreen(this.outcome, {super.key});

  final PuzzleOutcome outcome;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rules = ref.watch(puzzleRulesProvider);
    final log = ref.watch(puzzleLogProvider);
    final puzzle = rules.puzzles[outcome.index];
    final (:isWin, :isFast, :isUnhurt) = outcome.result;
    final record = outcome.record;
    final hintIn = log.lossesToHint(rules, outcome.index);
    final next = isWin
        ? log.openIn(rules).where((it) => it > outcome.index).firstOrNull
        : null;
    return GameScaffold(
      background: GameBackground.battlefield,
      shade: const BoxDecoration(color: Color(0xB3101414)),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    RibbonBanner(
                      isWin ? AppStrings.puzzleSolved : AppStrings.puzzleFailed,
                    ),
                    Text(
                      AppStrings.puzzleTitle(outcome.index + 1, puzzle.name),
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textOnDark,
                        shadows: AppTextStyles.inkOutline,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: PaperPanel(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            PuzzleStars(record.stars, size: 40),
                            const SizedBox(height: 12),
                            for (final (text, isNow, isEver) in [
                              (AppStrings.starWin, isWin, record.isSolved),
                              (
                                AppStrings.starFast(puzzle.roundGoal),
                                isFast,
                                record.isFast,
                              ),
                              (
                                AppStrings.starUnhurt,
                                isUnhurt,
                                record.isUnhurt,
                              ),
                            ])
                              _Goal(text, isNow: isNow, isEver: isEver),
                            if (!isWin) ...[
                              const SizedBox(height: 10),
                              Text(
                                hintIn == 0
                                    ? AppStrings.puzzleHintReady
                                    : AppStrings.puzzleHintLocked(hintIn),
                                textAlign: TextAlign.center,
                              ),
                            ],
                            if (!outcome.reward.isEmpty) ...[
                              const SizedBox(height: 12),
                              RewardTiles(
                                ref.watch(rewardTilesProvider)(outcome.reward),
                                size: 50,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GameButton(
                  AppStrings.puzzleAgain,
                  style: next == null
                      ? GameButtonStyle.red
                      : GameButtonStyle.teal,
                  width: 150,
                  onPressed: () => Navigator.pop(context),
                ),
                if (next != null) ...[
                  const SizedBox(width: 14),
                  GameButton(
                    AppStrings.puzzleNext,
                    width: 150,
                    onPressed: () {
                      // Đóng cả thế vừa giải để nút quay lại về danh sách.
                      final navigator = Navigator.of(context)..pop();
                      unawaited(
                        navigator.pushReplacementNamed(
                          AppRoutes.puzzle,
                          arguments: next,
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Goal extends StatelessWidget {
  const _Goal(this.text, {required this.isNow, required this.isEver});

  final String text;

  /// Đạt ở trận vừa rồi.
  final bool isNow;

  /// Đã đạt ở một trận nào đó.
  final bool isEver;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Row(
      children: [
        Opacity(opacity: isEver ? 1 : 0.22, child: const StarRow(1, size: 16)),
        const SizedBox(width: 4),
        Expanded(child: Text(text)),
        Text(
          isNow
              ? AppStrings.goalMet
              : isEver
              ? AppStrings.goalMetBefore
              : AppStrings.goalMissed,
          style: AppTextStyles.body.copyWith(
            color: isNow ? AppColors.ink : AppColors.textMuted,
          ),
        ),
      ],
    ),
  );
}
