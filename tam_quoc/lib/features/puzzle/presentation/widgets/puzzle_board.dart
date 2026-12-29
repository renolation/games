import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../../core/widgets/star_row.dart';
import '../../../battle/domain/entities/hero_profile.dart';
import '../../domain/entities/puzzle.dart';

/// Hai đội nhìn nhau qua vạch giữa. Ba dãy chạy ngang để thấy ai đối mặt ai.
class PuzzleBoard extends StatelessWidget {
  const PuzzleBoard({
    required this.puzzle,
    required this.heroes,
    required this.slots,
    required this.picked,
    required this.openerId,
    required this.onSlot,
    required this.onEnemy,
    super.key,
  });

  final Puzzle puzzle;
  final Map<String, HeroProfile> heroes;

  /// Tướng của người chơi theo ô.
  final Map<int, String> slots;
  final String? picked;
  final String? openerId;
  final ValueChanged<int> onSlot;
  final ValueChanged<String> onEnemy;

  static const _cell = Size(60, 72);
  static const _face = 48.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final lane = box.maxHeight / 3;
      final column = box.maxWidth / 6;
      Widget at(int slot, {required bool isEnemy, required Widget child}) {
        final row = (slot - 1) ~/ 3;
        final x = isEnemy ? 3.5 + row : 2.5 - row;
        // Lệch nhẹ để hai đội không dính vào vạch giữa.
        final shift = isEnemy ? 3.0 : -3.0;
        return Positioned(
          left: column * x - _cell.width / 2 + shift,
          top: lane * ((slot - 1) % 3 + 0.5) - _cell.height / 2,
          width: _cell.width,
          height: _cell.height,
          child: child,
        );
      }

      return Stack(
        clipBehavior: Clip.none,
        children: [
          for (var index = 0; index < 3; index++)
            Positioned(
              left: 0,
              right: 0,
              top: lane * index + 3,
              height: lane - 6,
              child: const DecoratedBox(
                decoration: BoxDecoration(color: Color(0x4D101818)),
              ),
            ),
          Positioned(
            left: box.maxWidth / 2 - 1.5,
            top: 0,
            bottom: 0,
            width: 3,
            child: const ColoredBox(color: Color(0xB3E9C878)),
          ),
          for (final slot in puzzle.shape.slots)
            at(
              slot,
              isEnemy: false,
              child: _Spot(
                slot: slot,
                hero: heroes[slots[slot]],
                isPicked: picked != null && slots[slot] == picked,
                isOpener: openerId != null && slots[slot] == openerId,
                onTap: () => onSlot(slot),
              ),
            ),
          for (final MapEntry(key: slot, value: id) in puzzle.enemies.entries)
            if (heroes[id] case final enemy?)
              at(
                slot,
                isEnemy: true,
                child: GameTap(
                  onTap: () => onEnemy(id),
                  label: AppStrings.puzzleEnemyAt(enemy.name, slot),
                  child: _Person(enemy),
                ),
              ),
        ],
      );
    },
  );
}

class _Spot extends StatelessWidget {
  const _Spot({
    required this.slot,
    required this.hero,
    required this.isPicked,
    required this.isOpener,
    required this.onTap,
  });

  final int slot;
  final HeroProfile? hero;
  final bool isPicked;
  final bool isOpener;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = isPicked
        ? const Color(0xFFFFFFFF)
        : slot <= 3
        ? const Color(0xFFFFC46B)
        : const Color(0xFFDCC2FF);
    return GameTap(
      onTap: onTap,
      selected: isPicked,
      label: [AppStrings.slot(slot), ?hero?.name].join(', '),
      child: hero == null
          ? Align(
              alignment: const Alignment(0, -0.4),
              child: Container(
                width: PuzzleBoard._face,
                height: PuzzleBoard._face,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.25),
                  border: Border.all(color: color, width: 2.5),
                ),
              ),
            )
          : _Person(hero!, isPicked: isPicked, isOpener: isOpener),
    );
  }
}

class _Person extends StatelessWidget {
  const _Person(this.hero, {this.isPicked = false, this.isOpener = false});

  final HeroProfile hero;
  final bool isPicked;
  final bool isOpener;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Stack(
        clipBehavior: Clip.none,
        children: [
          HeroFace(
            hero.id,
            hero.role,
            hero.faction,
            size: PuzzleBoard._face,
            isSelected: isPicked,
          ),
          // Đốm lửa đánh dấu người mở màn.
          if (isOpener)
            const Positioned(top: -7, right: -7, child: _OpenerMark()),
        ],
      ),
      SizedBox(
        height: 18,
        child: FittedBox(
          child: Text(
            hero.name,
            maxLines: 1,
            style: AppTextStyles.body.copyWith(
              color: AppColors.textOnDark,
              fontSize: 14,
              height: 1.2,
              shadows: AppTextStyles.inkOutline,
            ),
          ),
        ),
      ),
    ],
  );
}

class _OpenerMark extends StatelessWidget {
  const _OpenerMark();

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 24,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.red,
      border: Border.all(color: AppColors.gold, width: 1.5),
    ),
    child: const ExcludeSemantics(child: StarRow(1, size: 17)),
  );
}
