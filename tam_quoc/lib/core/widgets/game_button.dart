import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_layout.dart';
import '../constants/app_text_styles.dart';
import 'game_tap.dart';

/// Màu nút theo vai: [red] là việc chính, [teal] việc phụ, [gold] tùy chọn nổi
/// bật, [blue] thay thế cho việc chính.
enum GameButtonStyle {
  red([Color(0xFFC4502F), Color(0xFF8E2A1E)], AppColors.textOnDark),
  teal([Color(0xFF2F6D68), Color(0xFF183C3B)], Color(0xFFFBEFC9)),
  gold([Color(0xFFE9C878), Color(0xFFB98A3E)], AppColors.ink),
  blue([Color(0xFF3C6E90), Color(0xFF1F425B)], AppColors.textOnDark);

  const GameButtonStyle(this.colors, this.foreground);

  final List<Color> colors;
  final Color foreground;
}

class GameButton extends StatelessWidget {
  const GameButton(
    this.label, {
    required this.onPressed,
    this.style = GameButtonStyle.red,
    this.subtitle,
    this.width,
    this.isSmall = false,
    super.key,
  });

  final String label;

  /// Dòng nhỏ dưới tên nút, như giá hoặc số lượt còn lại.
  final String? subtitle;

  /// Null thì nút mờ đi và không bấm được.
  final VoidCallback? onPressed;
  final GameButtonStyle style;
  final double? width;

  /// Bản thấp hơn, dùng trong hàng của danh sách.
  final bool isSmall;

  static const _radius = BorderRadius.only(
    topLeft: Radius.circular(24),
    topRight: Radius.circular(6),
    bottomLeft: Radius.circular(6),
    bottomRight: Radius.circular(24),
  );
  static const _innerRadius = BorderRadius.only(
    topLeft: Radius.circular(22),
    topRight: Radius.circular(4),
    bottomLeft: Radius.circular(4),
    bottomRight: Radius.circular(22),
  );

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    final rim = style == GameButtonStyle.gold
        ? const Color(0xFF8A5A1E)
        : AppColors.gold;
    return GameTap(
      onTap: onPressed,
      child: Opacity(
        opacity: onPressed == null ? 0.5 : 1,
        child: Container(
          width: width,
          constraints: BoxConstraints(
            minWidth: AppLayout.minTapSize,
            minHeight: subtitle != null
                ? 58
                : isSmall
                ? AppLayout.minTapSize
                : 48,
          ),
          decoration: BoxDecoration(
            borderRadius: _radius,
            border: Border.all(color: AppColors.ink, width: 2),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: style.colors,
            ),
            boxShadow: const [
              BoxShadow(color: AppColors.ink, offset: Offset(0, 2)),
            ],
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: _innerRadius,
            border: Border.all(color: rim, width: 2),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: isSmall ? 8 : 14,
            vertical: 2,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: AppTextStyles.display(
                    isSmall ? 18 : 21,
                    color: style.foreground,
                  ),
                ),
              ),
              if (subtitle != null)
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    subtitle,
                    maxLines: 1,
                    style: AppTextStyles.body.copyWith(
                      color: style.foreground,
                      fontSize: 14,
                      height: 1.15,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
