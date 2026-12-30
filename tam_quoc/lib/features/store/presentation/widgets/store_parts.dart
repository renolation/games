import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/game_tap.dart';

/// Tấm nền tối có viền đồng ở đầu các thẻ của màn Nạp.
class StoreBanner extends StatelessWidget {
  const StoreBanner({
    required this.child,
    this.color = const Color(0xFF2B5876),
    super.key,
  });

  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color, AppColors.deepTeal],
      ),
      border: Border.all(color: AppColors.ink, width: 2),
    ),
    foregroundDecoration: BoxDecoration(
      border: Border.all(color: AppColors.gold, width: 2, strokeAlign: -2),
    ),
    child: DefaultTextStyle.merge(
      style: AppTextStyles.body.copyWith(color: AppColors.textOnDark),
      child: child,
    ),
  );
}

/// Chữ gạch chân dẫn sang màn khác.
class StoreLink extends StatelessWidget {
  const StoreLink(this.label, {required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    label: label,
    child: Container(
      height: 44,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        label,
        style: AppTextStyles.body.copyWith(
          fontSize: 17,
          color: AppColors.textSelected,
          decoration: TextDecoration.underline,
          decorationColor: AppColors.textSelected,
          shadows: AppTextStyles.inkOutline,
        ),
      ),
    ),
  );
}

/// Ghi chú nhỏ màu nhạt trên giấy.
class StoreNote extends StatelessWidget {
  const StoreNote(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: AppTextStyles.body.copyWith(
      fontSize: 15,
      color: AppColors.textMuted,
    ),
  );
}
