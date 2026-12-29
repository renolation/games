import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/drawing/game_icon.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/ink_progress_bar.dart';
import '../../domain/entities/quest_book.dart';
import '../../quests_di.dart';

/// Thanh điểm có 5 rương đứng ở các mốc.
class ChestTrack extends StatelessWidget {
  const ChestTrack(this.board, {required this.onOpen, super.key});

  final QuestBoard board;
  final ValueChanged<int> onOpen;

  static const _chestWidth = 48.0;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 60,
    child: LayoutBuilder(
      builder: (context, box) {
        // Rương cuối nằm trọn trong giấy nên thanh ngắn hơn nửa rương.
        final width = box.maxWidth - _chestWidth / 2;
        return Stack(
          children: [
            Positioned(
              left: 0,
              width: width,
              top: 16,
              child: InkProgressBar(board.points / 100),
            ),
            for (var i = 0; i < board.chests.length; i++)
              Positioned(
                left: width * QuestBook.pointsAt(i) / 100 - _chestWidth / 2,
                width: _chestWidth,
                child: _Chest(
                  points: QuestBook.pointsAt(i),
                  isOpened: board.openedChests.contains(i),
                  canOpen: board.canOpen(i),
                  onTap: () => onOpen(i),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class _Chest extends StatelessWidget {
  const _Chest({
    required this.points,
    required this.isOpened,
    required this.canOpen,
    required this.onTap,
  });

  final int points;
  final bool isOpened;
  final bool canOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: isOpened ? null : onTap,
    label:
        AppStrings.questChest(points) +
        (isOpened
            ? ', ${AppStrings.claimed}'
            : canOpen
            ? ', ${AppStrings.hasNews}'
            : ''),
    child: Column(
      children: [
        Container(
          width: 40,
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              if (canOpen)
                const BoxShadow(color: AppColors.star, blurRadius: 12),
            ],
          ),
          child: Opacity(
            opacity: isOpened ? 0.4 : 1,
            child: const GameIconView(GameIcon.chest, size: 36),
          ),
        ),
        Text(
          isOpened ? '✓' : '$points',
          style: AppTextStyles.body.copyWith(fontSize: 15, height: 1.2),
        ),
      ],
    ),
  );
}
