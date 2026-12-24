import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';

/// Nút dùng chung cho mọi menu. [isPrimary] tô vàng cho hành động chính;
/// [isVideo] thêm biểu tượng phát để người chơi biết sẽ xem quảng cáo.
class MenuButton extends StatelessWidget {
  const MenuButton({
    required this.label,
    required this.onPressed,
    this.subtitle,
    this.isPrimary = false,
    this.isVideo = false,
    this.height = 60,
    super.key,
  });

  final String label;
  final String? subtitle;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isVideo;
  final double height;

  @override
  Widget build(BuildContext context) {
    final foreground = isPrimary ? AppColors.background : AppColors.text;
    final subtitle = this.subtitle;
    return Opacity(
      opacity: onPressed == null ? 0.6 : 1,
      child: Material(
        color: switch ((isPrimary, isVideo)) {
          (true, _) => AppColors.primary,
          (_, true) => AppColors.video,
          _ => AppColors.card,
        },
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: isPrimary
              ? BorderSide.none
              : BorderSide(
                  color: isVideo ? AppColors.videoBorder : AppColors.border,
                  width: 3,
                ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Semantics(
            button: true,
            enabled: onPressed != null,
            child: SizedBox(
              width: double.infinity,
              height: height,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          if (isVideo)
                            Icon(Icons.play_arrow_rounded, color: foreground),
                          Text(
                            label,
                            style: TextStyle(
                              color: foreground,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle,
                          style: TextStyle(color: foreground, fontSize: 13),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
