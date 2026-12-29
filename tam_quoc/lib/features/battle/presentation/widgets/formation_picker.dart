import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../domain/entities/lineup.dart';

/// Chọn một trong sáu trận hình; null khi đóng cửa sổ.
Future<FormationShape?> showFormationPicker(
  BuildContext context,
  FormationShape current,
) => showGamePopup<FormationShape>(
  context,
  title: AppStrings.chooseShape,
  builder: (context) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 14,
    runSpacing: 14,
    children: [
      for (final shape in FormationShape.values)
        GameTap(
          onTap: () => Navigator.pop(context, shape),
          selected: shape == current,
          label: AppStrings.shape(shape),
          child: _ShapeCard(shape, isCurrent: shape == current),
        ),
    ],
  ),
);

class _ShapeCard extends StatelessWidget {
  const _ShapeCard(this.shape, {required this.isCurrent});

  final FormationShape shape;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) => Container(
    width: 136,
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(
      color: isCurrent ? const Color(0xFFF0D595) : AppColors.paper,
      border: Border.all(
        color: isCurrent ? AppColors.red : AppColors.paperOrnament,
        width: isCurrent ? 3 : 2,
      ),
    ),
    child: Column(
      children: [
        for (var lane = 0; lane < 3; lane++)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Hàng sau bên trái, hàng trước bên phải, như trên sân.
              for (final row in const [2, 1, 0])
                _Dot(
                  isUsed: shape.slots.contains(row * 3 + lane + 1),
                  isFront: row == 0,
                ),
            ],
          ),
        const SizedBox(height: 6),
        Text(AppStrings.shape(shape), style: AppTextStyles.display(18)),
      ],
    ),
  );
}

class _Dot extends StatelessWidget {
  const _Dot({required this.isUsed, required this.isFront});

  final bool isUsed;
  final bool isFront;

  @override
  Widget build(BuildContext context) => Container(
    width: 24,
    height: 15,
    margin: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      borderRadius: const BorderRadius.all(Radius.elliptical(12, 7.5)),
      color: !isUsed
          ? const Color(0xFFD5C69C)
          : isFront
          ? const Color(0xFFD9722B)
          : const Color(0xFF6F4C93),
    ),
  );
}
