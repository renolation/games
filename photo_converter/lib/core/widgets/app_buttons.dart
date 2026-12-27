import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../app_text_styles.dart';

const _shape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(14)),
);
const _padding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);
const _size = Size(double.infinity, 56);

/// Filled button for the one thing a screen is about.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton(this.label, {super.key, this.icon, this.onPressed});

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.text,
      disabledBackgroundColor: AppColors.subtle,
      disabledForegroundColor: AppColors.secondaryText,
      minimumSize: _size,
      padding: _padding,
      shape: _shape,
    ),
    child: _Label(label, icon),
  );
}

class SecondaryButton extends StatelessWidget {
  const SecondaryButton(this.label, {super.key, this.icon, this.onPressed});

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.text,
      disabledForegroundColor: AppColors.secondaryText,
      side: BorderSide(
        color: onPressed == null ? AppColors.line : AppColors.text,
        width: 1.5,
      ),
      minimumSize: _size,
      padding: _padding,
      shape: _shape,
    ),
    child: _Label(label, icon),
  );
}

/// Underlined text that acts as a button.
class LinkButton extends StatelessWidget {
  const LinkButton(this.label, {super.key, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      foregroundColor: AppColors.text,
      minimumSize: const Size(48, 48),
      padding: const EdgeInsets.symmetric(horizontal: 4),
    ),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: AppTextStyles.row.copyWith(
        color: onPressed == null ? AppColors.secondaryText : null,
        decoration: TextDecoration.underline,
      ),
    ),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.label, this.icon);

  final String label;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      if (icon != null) ...[Icon(icon, size: 24), const SizedBox(width: 10)],
      Flexible(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: AppTextStyles.button.copyWith(
            // The button decides, so that a disabled one looks disabled.
            color: DefaultTextStyle.of(context).style.color,
          ),
        ),
      ),
    ],
  );
}
