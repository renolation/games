import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/store_strings.dart';
import '../../../../core/widgets/game_button.dart';
import '../../domain/entities/store_catalog.dart';
import 'store_labels.dart';
import 'store_parts.dart';

/// Một gói có quyền kéo dài nhiều ngày: tên, các dòng quyền, nút mua và nút nhận.
class OfferBanner extends StatelessWidget {
  const OfferBanner(
    this.product, {
    required this.lines,
    required this.note,
    required this.color,
    required this.status,
    required this.onBuy,
    required this.claimLabel,
    required this.onClaim,
    this.title,
    super.key,
  });

  final StoreProduct product;

  /// Null thì dùng tên gói.
  final String? title;
  final List<String> lines;
  final String note;
  final Color color;
  final String? status;

  /// Null thì không còn nút mua.
  final VoidCallback? onBuy;
  final String? claimLabel;
  final VoidCallback? onClaim;

  @override
  Widget build(BuildContext context) => StoreBanner(
    color: color,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title ?? productName(product),
                style: AppTextStyles.display(28, color: AppColors.textOnDark),
              ),
            ),
            Text(
              status ?? StoreStrings.price(product.price),
              style: AppTextStyles.display(21, color: AppColors.textSelected),
            ),
          ],
        ),
        const SizedBox(height: 6),
        for (final line in lines)
          Text('•  $line', style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 6),
        Text(note, style: const TextStyle(fontSize: 15)),
        const SizedBox(height: 10),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 10,
          runSpacing: 8,
          children: [
            if (onBuy != null)
              GameButton(
                StoreStrings.price(product.price),
                width: 128,
                style: claimLabel == null
                    ? GameButtonStyle.red
                    : GameButtonStyle.gold,
                onPressed: onBuy,
              ),
            if (claimLabel case final label?)
              GameButton(label, width: 172, onPressed: onClaim),
          ],
        ),
      ],
    ),
  );
}
