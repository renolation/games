import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

const _pill = StadiumBorder();

/// Nút chính, bo tròn hết, nền màu nhấn.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isBusy = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool isBusy;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: isBusy ? null : onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size.fromHeight(50),
      shape: _pill,
      backgroundColor: context.colors.accent,
      foregroundColor: context.colors.onAccent,
      disabledBackgroundColor: context.colors.surfaceMuted,
      disabledForegroundColor: context.colors.textMuted,
      textStyle: Theme.of(context).textTheme.labelLarge,
    ),
    child: isBusy
        ? SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: context.colors.textMuted,
              semanticsLabel: label,
            ),
          )
        : Text(label, textAlign: TextAlign.center),
  );
}

/// Nút phụ, nền xám nhạt.
class SoftButton extends StatelessWidget {
  const SoftButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.expand = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool expand;

  @override
  Widget build(BuildContext context) => FilledButton.icon(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: expand ? const Size.fromHeight(50) : const Size(0, 50),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      shape: _pill,
      backgroundColor: context.colors.surfaceMuted,
      foregroundColor: context.colors.text,
      textStyle: Theme.of(context).textTheme.labelLarge,
    ),
    icon: icon == null ? null : Icon(icon, size: 22),
    // Chữ hệ thống cỡ lớn thì thu lại cho vừa, không ngắt giữa từ.
    label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
  );
}

class OutlineButton extends StatelessWidget {
  const OutlineButton({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(50),
      shape: _pill,
      side: BorderSide(color: context.colors.control),
      foregroundColor: context.colors.text,
      textStyle: Theme.of(context).textTheme.labelLarge,
    ),
    child: Text(label, textAlign: TextAlign.center),
  );
}

/// Nút tròn màu nhấn chỉ có biểu tượng. [label] dành cho trình đọc màn hình.
class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.dimension = 48,
    this.iconSize = 24,
    this.isBusy = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final double dimension;
  final double iconSize;

  /// Vòng xoay chạy quanh nút; nút vẫn bấm được.
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox.square(
      dimension: dimension,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IconButton(
            onPressed: onPressed,
            tooltip: label,
            style: IconButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: colors.onAccent,
              disabledBackgroundColor: colors.surfaceMuted,
              disabledForegroundColor: colors.textMuted,
            ),
            icon: Icon(icon, size: iconSize),
          ),
          if (isBusy)
            IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.all(3),
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: colors.onAccent,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
