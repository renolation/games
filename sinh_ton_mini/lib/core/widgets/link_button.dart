import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';

/// Dòng chữ bấm được, mở một màn thông tin phụ.
class LinkButton extends StatelessWidget {
  const LinkButton(this.label, {required this.onPressed, super.key});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontSize: 14,
            decoration: TextDecoration.underline,
            decorationColor: AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}
