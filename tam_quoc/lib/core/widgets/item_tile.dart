import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../constants/app_text_styles.dart';
import '../drawing/game_icon.dart';
import '../entities/game_resource.dart';
import '../utils/formatters.dart';

/// Nội dung của một ô quà, dùng khi danh sách quà gồm nhiều loại.
typedef TileData = ({
  GameIcon? icon,
  String? imagePath,
  String name,
  String quantity,
  Color color,
});

/// Ô vuông của một món đồ hoặc phần thưởng, số lượng ở góc dưới.
class ItemTile extends StatelessWidget {
  const ItemTile({
    required this.icon,
    required this.name,
    required this.quantity,
    required this.color,
    this.imagePath,
    this.size = 54,
    super.key,
  });

  ItemTile.data(TileData data, {double size = 54, Key? key})
    : this(
        icon: data.icon,
        imagePath: data.imagePath,
        name: data.name,
        quantity: data.quantity,
        color: data.color,
        size: size,
        key: key,
      );

  ItemTile.resource(
    GameResource resource,
    int amount, {
    double size = 54,
    Key? key,
  }) : this(
         icon: GameIcon.of(resource),
         name: AppStrings.resource(resource),
         quantity: formatCompact(amount),
         color: resourceColors[resource]!,
         size: size,
         key: key,
       );

  static const resourceColors = {
    GameResource.gold: Color(0xFF8A5A1E),
    GameResource.jade: Color(0xFF2F6B4C),
    GameResource.exp: Color(0xFF2F5D86),
    GameResource.breakthroughPill: Color(0xFF6F4C93),
    GameResource.recruitOrder: Color(0xFF8E2A1E),
    GameResource.ember: Color(0xFF8E2A1E),
    GameResource.merit: Color(0xFFB9762B),
  };

  final GameIcon? icon;

  /// Dùng hình thay cho biểu tượng, như mặt tướng.
  final String? imagePath;
  final String name;
  final String quantity;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$name $quantity'.trimRight(),
    excludeSemantics: true,
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: AppColors.ink, width: 2),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color, const Color(0xFF221C18)],
        ),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: AppColors.gold, width: 2, strokeAlign: -2),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (icon case final icon?) GameIconView(icon, size: size - 22),
          if (imagePath case final path?)
            Padding(
              padding: const EdgeInsets.all(3),
              child: Image.asset(path, excludeFromSemantics: true),
            ),
          Positioned(
            left: 4,
            right: 4,
            bottom: 1,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                quantity,
                style: AppTextStyles.body.copyWith(
                  color: const Color(0xFFFFFFFF),
                  fontSize: 14,
                  height: 1.15,
                  shadows: AppTextStyles.inkOutline,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
