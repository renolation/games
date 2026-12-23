import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';

class ScreenTitle extends StatelessWidget {
  const ScreenTitle(
    this.text, {
    this.color = AppColors.primary,
    this.fontSize = 32,
    super.key,
  });

  final String text;
  final Color color;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
