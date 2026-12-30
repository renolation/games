import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/store_strings.dart';
import '../../domain/entities/store_catalog.dart';
import '../../store_controller.dart';
import '../../store_di.dart';
import 'offer_banner.dart';
import 'purchase_flow.dart';
import 'store_labels.dart';

/// Thẻ Tháng và Thẻ Trọn Đời.
class CardTab extends ConsumerWidget {
  const CardTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rights = ref.watch(storeRightsProvider);
    final catalog = rights.catalog;
    final month = catalog.only(ProductKind.monthCard);
    final life = catalog.only(ProductKind.lifeCard);
    final waiting = rights.monthCardWaiting;
    return Column(
      children: [
        OfferBanner(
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
                    ? StoreStrings.claimDays(waiting)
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
        OfferBanner(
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
