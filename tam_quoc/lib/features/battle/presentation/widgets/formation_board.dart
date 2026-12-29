import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../../core/widgets/trait_tag.dart';
import '../../../heroes/domain/entities/roster_hero.dart';
import '../../../heroes/heroes_di.dart';
import '../../domain/entities/lineup.dart';

/// Chín ô đứng. Cột phải là hàng trước (ô 1-3), cột trái là hàng sau (ô 7-9).
class FormationBoard extends StatelessWidget {
  const FormationBoard({
    required this.lineup,
    required this.squad,
    required this.picked,
    required this.onSlot,
    super.key,
  });

  final Lineup lineup;
  final Squad squad;
  final String? picked;
  final ValueChanged<int> onSlot;

  static const _columns = [0.77, 0.5, 0.23];
  static const _tile = Size(88, 50);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      // Chừa chỗ phía trên cho đầu của tướng đứng dãy đầu.
      final headroom = min(76.0, box.maxHeight * 0.28);
      final step = (box.maxHeight - headroom - 8) / 3;
      final figure = min(92.0, headroom + 26);
      Offset centerOf(int slot) => Offset(
        _columns[(slot - 1) ~/ 3] * box.maxWidth,
        headroom + step * ((slot - 1) % 3 + 0.5),
      );
      return Stack(
        clipBehavior: Clip.none,
        children: [
          for (var slot = 1; slot <= 9; slot++)
            Positioned(
              left: centerOf(slot).dx - _tile.width / 2,
              top: centerOf(slot).dy - _tile.height / 2,
              child: _Slot(
                slot: slot,
                isUsed: lineup.shape.slots.contains(slot),
                isEmpty: !lineup.slots.containsKey(slot),
                isPicked: picked != null && lineup.slots[slot] == picked,
                onTap: () => onSlot(slot),
              ),
            ),
          // Dãy trên vẽ trước để tướng phía dưới che lên.
          for (var row = 0; row < 3; row++)
            for (final MapEntry(key: slot, value: hero) in squad.heroes.entries)
              if ((slot - 1) % 3 == row)
                Positioned(
                  left: centerOf(slot).dx - 46,
                  top: centerOf(slot).dy + 12 - figure,
                  width: 92,
                  height: figure,
                  child: IgnorePointer(
                    child: _Standing(hero, isPicked: hero.id == picked),
                  ),
                ),
        ],
      );
    },
  );
}

class _Slot extends StatelessWidget {
  const _Slot({
    required this.slot,
    required this.isUsed,
    required this.isEmpty,
    required this.isPicked,
    required this.onTap,
  });

  final int slot;
  final bool isUsed;
  final bool isEmpty;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: isUsed ? onTap : null,
    label: AppStrings.slot(slot),
    child: SizedBox.fromSize(
      size: FormationBoard._tile,
      child: CustomPaint(
        painter: _SlotPainter(
          isUsed: isUsed,
          isFront: slot <= 3,
          isPicked: isPicked,
        ),
        child: isUsed && isEmpty
            ? Center(
                child: Text(
                  AppStrings.emptySlot,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textOnDark,
                    fontSize: 14,
                    shadows: AppTextStyles.inkOutline,
                  ),
                ),
              )
            : null,
      ),
    ),
  );
}

class _SlotPainter extends CustomPainter {
  const _SlotPainter({
    required this.isUsed,
    required this.isFront,
    required this.isPicked,
  });

  final bool isUsed;
  final bool isFront;
  final bool isPicked;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(3);
    final (fill, line) = !isUsed
        ? (const Color(0x405A503C), const Color(0x666B614C))
        : isFront
        ? (const Color(0x99E88230), const Color(0xFFFFC46B))
        : (const Color(0x8C8C60BE), const Color(0xFFDCC2FF));
    canvas
      ..drawOval(rect, Paint()..color = fill)
      ..drawOval(
        rect,
        Paint()
          ..color = isPicked ? const Color(0xFFFFFFFF) : line
          ..style = PaintingStyle.stroke
          ..strokeWidth = isPicked ? 4 : 2.5,
      )
      ..drawOval(
        rect.deflate(7),
        Paint()
          ..color = line.withValues(alpha: line.a * 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
  }

  @override
  bool shouldRepaint(_SlotPainter oldDelegate) =>
      oldDelegate.isUsed != isUsed ||
      oldDelegate.isFront != isFront ||
      oldDelegate.isPicked != isPicked;
}

class _Standing extends StatelessWidget {
  const _Standing(this.hero, {required this.isPicked});

  final RosterHero hero;
  final bool isPicked;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TraitTag.faction(hero.profile.faction),
          Container(
            color: AppColors.chip,
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Text(
              AppStrings.level(hero.owned.level),
              maxLines: 1,
              style: AppTextStyles.body.copyWith(
                color: isPicked ? AppColors.textSelected : AppColors.paper,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
      Expanded(child: HeroFigure(hero.id, hero.profile.role)),
    ],
  );
}
