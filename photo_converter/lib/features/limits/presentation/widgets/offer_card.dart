import 'package:material_ui/material_ui.dart';

import '../../../../core/app_colors.dart';
import '../../../../core/app_text_styles.dart';

/// Large button with an explanation of what it gives.
class OfferCard extends StatelessWidget {
  const OfferCard({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    this.isPrimary = false,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String detail;
  final bool isPrimary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      enabled: onTap != null,
      child: Material(
        color: isPrimary ? AppColors.primary : AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isPrimary ? AppColors.primary : AppColors.text,
            width: 1.5,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
            child: Row(
              children: [
                Icon(icon, size: 26, color: AppColors.text),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTextStyles.row),
                      Text(
                        detail,
                        style: AppTextStyles.detail.copyWith(
                          color: isPrimary ? AppColors.text : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
