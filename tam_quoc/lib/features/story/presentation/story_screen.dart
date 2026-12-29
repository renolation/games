import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_row.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../campaign/campaign_di.dart';
import '../../campaign/domain/entities/stage.dart';
import '../story_di.dart';

/// Đọc lại cốt truyện các chương đã tới.
class StoryScreen extends ConsumerStatefulWidget {
  const StoryScreen({super.key});

  @override
  ConsumerState<StoryScreen> createState() => _StoryScreenState();
}

class _StoryScreenState extends ConsumerState<StoryScreen> {
  final _currentRow = GlobalKey();
  late final int _current = Stage.chapterOf(
    (ref.read(campaignProvider).normalCleared + 1).clamp(1, Stage.count),
  );
  late int? _open = _current;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _currentRow.currentContext;
      if (row != null) unawaited(Scrollable.ensureVisible(row));
    });
  }

  @override
  Widget build(BuildContext context) {
    final names = ref.watch(campaignMapProvider).chapters;
    final cleared = ref.watch(campaignProvider).normalCleared;
    final story = ref.watch(storyProvider);
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(AppStrings.story, trailing: [MoneyChips()]),
      bottom: const BackFooter(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: PaperPanel(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (var chapter = 1; chapter <= names.length; chapter++)
                  _ChapterRow(
                    key: chapter == _current ? _currentRow : null,
                    chapter: chapter,
                    name: names[chapter - 1],
                    intro: story[chapter - 1].intro,
                    ending: cleared >= chapter * Stage.perChapter
                        ? story[chapter - 1].ending
                        : null,
                    isReached: cleared >= (chapter - 1) * Stage.perChapter,
                    isOpen: _open == chapter,
                    onToggle: () => setState(
                      () => _open = _open == chapter ? null : chapter,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const _ChapterRow({
    required this.chapter,
    required this.name,
    required this.intro,
    required this.ending,
    required this.isReached,
    required this.isOpen,
    required this.onToggle,
    super.key,
  });

  final int chapter;
  final String name;
  final String intro;

  /// Null khi chưa hạ trùm chương này.
  final String? ending;
  final bool isReached;
  final bool isOpen;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: isReached ? 1 : 0.5,
    child: PaperRow(
      padding: EdgeInsets.only(bottom: isOpen && isReached ? 12 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GameTap(
            onTap: isReached ? onToggle : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 50),
              child: Row(
                children: [
                  SizedBox(
                    width: 34,
                    child: Text(
                      '$chapter',
                      style: AppTextStyles.display(23, color: AppColors.red),
                    ),
                  ),
                  Expanded(child: Text(name, style: AppTextStyles.display(20))),
                  Text(
                    !isReached
                        ? AppStrings.notOpenYet
                        : isOpen
                        ? AppStrings.collapse
                        : AppStrings.read,
                  ),
                ],
              ),
            ),
          ),
          if (isOpen && isReached)
            Padding(
              padding: const EdgeInsets.only(left: 34),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  Text(intro, style: AppTextStyles.body.copyWith(fontSize: 17)),
                  Text(
                    ending ??
                        AppStrings.endingAfter(
                          Stage.labelOf(chapter * Stage.perChapter),
                        ),
                    style: AppTextStyles.body.copyWith(
                      fontSize: 17,
                      color: AppColors.teal,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
