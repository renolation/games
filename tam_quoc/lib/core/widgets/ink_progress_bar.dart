import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';

class InkProgressBar extends StatelessWidget {
  const InkProgressBar(
    this.value, {
    this.height = 12,
    this.colors = AppColors.barFill,
    super.key,
  });

  /// Từ 0 tới 1; ngoài khoảng thì được kéo về mép.
  final double value;
  final double height;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => Container(
    height: height + 3,
    alignment: Alignment.centerLeft,
    decoration: BoxDecoration(
      color: AppColors.barTrack,
      border: Border.all(color: AppColors.ink, width: 1.5),
    ),
    child: FractionallySizedBox(
      widthFactor: value.clamp(0, 1).toDouble(),
      heightFactor: 1,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: colors,
          ),
        ),
      ),
    ),
  );
}
