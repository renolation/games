import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/ink_progress_bar.dart';
import '../../../core/widgets/lock_icon.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/reward_popup.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../inventory/inventory_di.dart';
import '../domain/entities/puzzle.dart';
import '../puzzle_di.dart';
import 'widgets/puzzle_stars.dart';

/// Tàn Cục: sáu quyển, mỗi quyển mười thế.
class PuzzleListScreen extends ConsumerStatefulWidget {
  const PuzzleListScreen({super.key});

  @override
  ConsumerState<PuzzleListScreen> createState() => _PuzzleListScreenState();
}

class _PuzzleListScreenState extends ConsumerState<PuzzleListScreen> {
  /// Quyển người chơi tự chọn; null là quyển đang giải dở.
  int? _chosen;

  void _claim() {
    final reward = ref.read(puzzleControllerProvider).claim();
    if (reward.isEmpty) return;
    unawaited(
      showRewards(context, tiles: ref.read(rewardTilesProvider)(reward)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rules = ref.watch(puzzleRulesProvider);
    final log = ref.watch(puzzleLogProvider);
    final next = log.openIn(rules).firstOrNull;
    final book = _chosen ?? (next == null ? 0 : rules.bookOf(next));
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(
        AppStrings.puzzles,
        trailing: [
          MoneyChips([GameResource.jade]),
        ],
      ),
      bottom: const BackFooter(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
        children: [
          Row(
            children: [
              for (var index = 0; index < rules.books.length; index++)
                Expanded(
                  child: _BookTab(
                    index: index,
                    isSelected: index == book,
                    onTap: () => setState(() => _chosen = index),
                  ),
                ),
            ],
          ),
          PaperPanel(
            padding: const EdgeInsets.all(18),
            child: _Book(rules: rules, book: book, next: next),
          ),
          const SizedBox(height: 10),
          PaperPanel(
            padding: const EdgeInsets.all(18),
            child: _Milestones(rules: rules, onClaim: _claim),
          ),
        ],
      ),
    );
  }
}

class _BookTab extends StatelessWidget {
  const _BookTab({
    required this.index,
    required this.isSelected,
    required this.onTap,
  });

  final int index;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: GameTap(
      onTap: onTap,
      selected: isSelected,
      label: AppStrings.puzzleBook(index + 1),
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? AppColors.gold : const Color(0xE614292A),
          border: Border.all(color: AppColors.ink, width: 2),
        ),
        child: Text(
          '${index + 1}',
          style: AppTextStyles.display(
            20,
            color: isSelected ? AppColors.ink : AppColors.textOnDark,
          ),
        ),
      ),
    ),
  );
}

class _Book extends ConsumerWidget {
  const _Book({required this.rules, required this.book, required this.next});

  final PuzzleRules rules;
  final int book;

  /// Thế nên giải kế tiếp.
  final int? next;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final log = ref.watch(puzzleLogProvider);
    final open = log.openIn(rules);
    final data = rules.books[book];
    final first = rules.firstOf(book);
    void enter(int index) {
      if (!log.isOpen(rules, index)) {
        return showGameToast(context, AppStrings.puzzleLocked(rules.openAhead));
      }
      unawaited(
        Navigator.pushNamed(context, AppRoutes.puzzle, arguments: index),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${AppStrings.puzzleBook(book + 1)}: ${data.name}',
                style: AppTextStyles.display(21),
              ),
            ),
            Text(
              AppStrings.starsOutOf(
                log.starsIn(rules, book),
                data.puzzles.length * PuzzleRules.maxStars,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          data.lesson,
          style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 5,
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 0.84,
          children: [
            for (var i = 0; i < data.puzzles.length; i++)
              if (first + i case final index)
                CoachTarget(
                  index == next ? 'puzzle.next' : 'puzzle.$index',
                  child: _PuzzleTile(
                    number: index + 1,
                    name: data.puzzles[i].name,
                    stars: log.of(index).stars,
                    isOpen: log.of(index).isSolved || open.contains(index),
                    isNext: index == next,
                    onTap: () => enter(index),
                  ),
                ),
          ],
        ),
      ],
    );
  }
}

class _PuzzleTile extends StatelessWidget {
  const _PuzzleTile({
    required this.number,
    required this.name,
    required this.stars,
    required this.isOpen,
    required this.isNext,
    required this.onTap,
  });

  final int number;
  final String name;
  final int stars;
  final bool isOpen;
  final bool isNext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    label: isOpen
        ? '${AppStrings.puzzleTitle(number, name)}, ${AppStrings.stars(stars)}'
        : AppStrings.puzzleClosed(number),
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isNext ? AppColors.red : AppColors.ink,
          width: isNext ? 3 : 2,
        ),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: isOpen
              ? const [Color(0xFFF0D595), Color(0xFFD8BE82)]
              : const [Color(0xFFCFC6AE), Color(0xFFB9AE93)],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '$number',
            style: AppTextStyles.display(
              24,
              color: isOpen ? AppColors.ink : AppColors.textMuted,
            ).copyWith(height: 1.1),
          ),
          const SizedBox(height: 4),
          if (isOpen) PuzzleStars(stars) else const LockIcon(size: 18),
        ],
      ),
    ),
  );
}

class _Milestones extends ConsumerWidget {
  const _Milestones({required this.rules, required this.onClaim});

  final PuzzleRules rules;
  final VoidCallback onClaim;

  /// Số mốc hiện cùng lúc; mốc đã nhận thì nhường chỗ cho mốc sau.
  static const _shown = 3;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final log = ref.watch(puzzleLogProvider);
    final waiting = ref.watch(waitingPuzzleGiftsProvider);
    final left = [
      for (final milestone in rules.milestones)
        if (!log.claimed.contains(milestone.stars)) milestone,
    ].take(_shown).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                AppStrings.puzzleGifts,
                style: AppTextStyles.display(21),
              ),
            ),
            Text(AppStrings.starsOutOf(log.stars, rules.starTotal)),
          ],
        ),
        if (left.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              AppStrings.puzzleGiftsDone,
              style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
            ),
          ),
        for (final milestone in left)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Row(
              children: [
                RewardTiles(
                  ref.watch(rewardTilesProvider)(milestone.reward),
                  size: 46,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppStrings.enoughStars(milestone.stars)),
                      const SizedBox(height: 4),
                      InkProgressBar(log.stars / milestone.stars, height: 8),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 92,
                  child: waiting.contains(milestone.stars)
                      ? GameButton(
                          AppStrings.claim,
                          isSmall: true,
                          onPressed: onClaim,
                        )
                      : Text(
                          AppStrings.starsMissing(milestone.stars - log.stars),
                          textAlign: TextAlign.end,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
