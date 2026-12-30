import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/store_strings.dart';
import '../../../../core/widgets/game_button.dart';
import '../../domain/entities/store_catalog.dart';
import '../../store_controller.dart';
import '../../store_di.dart';
import 'purchase_flow.dart';
import 'store_labels.dart';
import 'store_parts.dart';

/// Thẻ Tháng và Thẻ Trọn Đời.
class CardTab extends ConsumerWidget {
  const CardTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rights = ref.watch(storeRightsProvider);
    final catalog = rights.catalog;
    final month = catalog.only(ProductKind.monthCard);
    final life = catalog.only(ProductKind.lifeCard);
    final waiting = rights.monthCardWaiting * catalog.monthCardJade;
    return Column(
      children: [
        _Card(
          month,
          lines: productLines(month, catalog),
          note: StoreStrings.monthNote,
          color: const Color(0xFF2B5876),
          status: rights.hasMonthCard
              ? StoreStrings.daysLeft(rights.monthCardDaysLeft)
              : null,
          onBuy: () => unawaited(buyProduct(context, ref, month)),
          claimLabel: rights.hasMonthCard || waiting > 0
              ? waiting > 0
                    ? StoreStrings.claimJade(waiting)
                    : StoreStrings.claimedToday
              : null,
          onClaim: waiting == 0
              ? null
              : () => showClaimed(
                  context,
                  ref,
                  ref.read(storeControllerProvider).claimMonthCard(),
                ),
        ),
        const SizedBox(height: 12),
        _Card(
          life,
          lines: productLines(life, catalog),
          note: StoreStrings.lifeNote,
          color: const Color(0xFF7D2A20),
          status: rights.hasLifeCard ? StoreStrings.owned : null,
          onBuy: rights.hasLifeCard
              ? null
              : () => unawaited(buyProduct(context, ref, life)),
          claimLabel: !rights.hasLifeCard
              ? null
              : rights.canClaimLifeCard
              ? StoreStrings.claimJade(catalog.lifeCardJade)
              : StoreStrings.claimedToday,
          onClaim: !rights.canClaimLifeCard
              ? null
              : () => showClaimed(
                  context,
                  ref,
                  ref.read(storeControllerProvider).claimLifeCard(),
                ),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card(
    this.product, {
    required this.lines,
    required this.note,
    required this.color,
    required this.status,
    required this.onBuy,
    required this.claimLabel,
    required this.onClaim,
  });

  final StoreProduct product;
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
                productName(product),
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
