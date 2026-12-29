import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../constants/app_text_styles.dart';
import '../utils/formatters.dart';

/// Dải đỏ ghi lực chiến.
class PowerTag extends StatelessWidget {
  const PowerTag(this.power, {super.key});

  final int power;

  @override
  Widget build(BuildContext context) => Container(
    height: 24,
    padding: const EdgeInsets.only(left: 8, right: 16),
    alignment: Alignment.centerLeft,
    decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [Color(0xFFC4502F), Color(0x00C4502F)]),
    ),
    child: Text.rich(
      TextSpan(
        text: '${AppStrings.power} ',
        children: [
          TextSpan(
            text: formatThousands(power),
            style: const TextStyle(
              fontFamily: AppTextStyles.bodyFamily,
              fontSize: 18,
            ),
          ),
        ],
      ),
      maxLines: 1,
      style: AppTextStyles.display(16, color: AppColors.textOnDark),
    ),
  );
}
