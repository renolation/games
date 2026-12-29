import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_popup.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/ink_progress_bar.dart';
import '../../../core/widgets/lock_icon.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_tabs.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../campaign_di.dart';
import '../domain/entities/campaign_progress.dart';
import '../domain/entities/stage.dart';

/// Các chương ở ba độ khó, mở ra là tới chương đang đánh. Chọn chương đang đánh thì về lại bản đồ.
class ChaptersScreen extends ConsumerStatefulWidget {
  const ChaptersScreen({super.key});

  @override
  ConsumerState<ChaptersScreen> createState() => _ChaptersScreenState();
}

class _ChaptersScreenState extends ConsumerState<ChaptersScreen> {
  late Difficulty _shown = ref.read(campaignProvider).difficulty;
  late final _scroll = ScrollController(initialScrollOffset: _offsetOf(_shown));

  static const _cardHeight = 108.0;
  static const _cardGap = 10.0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  int _currentIn(Difficulty difficulty) {
    final progress = ref.read(campaignProvider);
    return Stage.chapterOf(
      progress.nextStage(difficulty) ??
          progress.clearedIn(difficulty).clamp(1, Stage.count),
    );
  }

  /// Chừa một chương phía trên để thấy đường vừa đi qua.
  double _offsetOf(Difficulty difficulty) =>
      max(0, _currentIn(difficulty) - 2) * (_cardHeight + _cardGap);

  void _show(Difficulty difficulty) {
    setState(() => _shown = difficulty);
    _scroll.jumpTo(
      min(_offsetOf(difficulty), _scroll.position.maxScrollExtent),
    );
  }

  void _enter() {
    ref.read(campaignControllerProvider).selectDifficulty(_shown);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(campaignProvider);
    final map = ref.watch(campaignMapProvider);
    final next = progress.nextStage(_shown);
    final current = _currentIn(_shown);
    return GameScaffold(
      background: GameBackground.mountain,
      header: const ScreenTitleBar(
        AppStrings.chapters,
        trailing: [MoneyChips()],
      ),
      bottom: BackFooter(
        actions: [
          GameButton(
            AppStrings.story,
            style: GameButtonStyle.teal,
            width: 122,
            onPressed: () =>
                unawaited(Navigator.pushNamed(context, AppRoutes.story)),
          ),
          if (next != null)
            GameButton(
              AppStrings.goToStage(Stage.labelOf(next)),
              width: 136,
              onPressed: _enter,
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Column(
          children: [
            PaperTabs(
              spot: 'chapters',
              labels: [
                for (final difficulty in Difficulty.values)
                  AppStrings.difficulty(difficulty),
              ],
              current: _shown.index,
              onSelected: (index) => _show(Difficulty.values[index]),
            ),
            Expanded(
              child: ListView.separated(
                controller: _scroll,
                padding: const EdgeInsets.symmetric(vertical: 10),
                itemCount: map.chapters.length,
                separatorBuilder: (_, _) => const SizedBox(height: _cardGap),
                itemBuilder: (_, index) {
                  final chapter = index + 1;
                  final isOpen = progress.isChapterOpen(_shown, chapter);
                  final isCurrent = isOpen && chapter == current;
                  return _ChapterCard(
                    name: map.chapters[index],
                    chapter: chapter,
                    stages: map.chapterStages(_shown, chapter),
                    cleared:
                        (progress.clearedIn(_shown) - index * Stage.perChapter)
                            .clamp(0, Stage.perChapter),
                    lock: isOpen ? null : _lockReason(progress, chapter),
                    isCurrent: isCurrent,
                    onTap: !isOpen
                        ? () => _showLocked(map.chapters[index], chapter)
                        : isCurrent
                        ? _enter
                        : null,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Điều kiện còn thiếu: chương trước ở cùng mức, hoặc chương này ở mức dưới.
  String _lockReason(CampaignProgress progress, int chapter) {
    final below = CampaignProgress.belowOf(_shown);
    final before = (chapter - 1) * Stage.perChapter;
    if (below == null) {
      return AppStrings.openAfterStage(Stage.labelOf(before));
    }
    final needed = chapter * Stage.perChapter;
    final unlock = CampaignProgress.unlockStage(_shown);
    final needsBelow = needed > unlock ? needed : unlock;
    return progress.clearedIn(below) < needsBelow
        ? AppStrings.openAfterHardStage(
            Stage.labelOf(needsBelow),
            AppStrings.difficulty(below),
          )
        : AppStrings.openAfterHardStage(
            Stage.labelOf(before),
            AppStrings.difficulty(_shown),
          );
  }

  void _showLocked(String name, int chapter) {
    final reason = _lockReason(ref.read(campaignProvider), chapter);
    unawaited(
      showGamePopup<void>(
        context,
        title: AppStrings.locked,
        builder: (_) => Column(
          children: [
            const LockIcon(size: 64),
            const SizedBox(height: 8),
            Text(
              '${AppStrings.chapters} $chapter: $name',
              textAlign: TextAlign.center,
              style: AppTextStyles.display(25),
            ),
            Text('$reason.', textAlign: TextAlign.center),
          ],
        ),
        actions: (context) => [
          GameButton(
            AppStrings.close,
            style: GameButtonStyle.teal,
            width: 150,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

class _ChapterCard extends ConsumerWidget {
  const _ChapterCard({
    required this.name,
    required this.chapter,
    required this.stages,
    required this.cleared,
    required this.lock,
    required this.isCurrent,
    required this.onTap,
  });

  final String name;
  final int chapter;
  final List<Stage> stages;
  final int cleared;

  /// Lời báo khi còn khóa; null khi đã mở.
  final String? lock;
  final bool isCurrent;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lock = this.lock;
    final boss = ref.watch(heroesProvider)[stages.last.bossId]!;
    final text = AppTextStyles.body.copyWith(
      color: AppColors.textOnDark,
      fontSize: 16,
      height: 1.2,
    );
    return GameTap(
      onTap: onTap,
      child: Container(
        height: _ChaptersScreenState._cardHeight,
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          border: Border.all(
            color: lock == null ? AppColors.gold : const Color(0xFF6E5A46),
            width: 2,
          ),
          gradient: LinearGradient(
            colors: lock != null
                ? const [Color(0xFF33312D), Color(0xFF5B5952)]
                : isCurrent
                ? const [Color(0xFF7D2A20), Color(0xFFC9822E)]
                : const [AppColors.deepTeal, AppColors.teal],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: 6,
              top: 4,
              bottom: 0,
              width: 120,
              child: Opacity(
                opacity: lock == null ? 1 : 0.4,
                child: HeroFigure(boss.id, boss.role, isFlipped: true),
              ),
            ),
            Positioned(
              left: 14,
              top: 8,
              right: 110,
              bottom: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    child: Text(
                      AppStrings.chapterLevels(
                        chapter,
                        stages.first.enemies.first.level,
                        stages.last.enemies.first.level,
                      ),
                      style: text.copyWith(color: AppColors.star),
                    ),
                  ),
                  FittedBox(
                    child: Text(
                      name,
                      style: AppTextStyles.display(
                        25,
                        color: AppColors.textOnDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  if (lock != null)
                    Row(
                      children: [
                        const LockIcon(size: 22),
                        const SizedBox(width: 6),
                        Expanded(child: Text(lock, style: text)),
                      ],
                    )
                  else
                    Row(
                      children: [
                        SizedBox(
                          width: 120,
                          child: InkProgressBar(cleared / Stage.perChapter),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            AppStrings.chapterProgress(
                              cleared,
                              Stage.perChapter,
                            ),
                            maxLines: 1,
                            style: text,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
