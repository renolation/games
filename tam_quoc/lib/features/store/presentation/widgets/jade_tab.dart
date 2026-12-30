import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/constants/store_strings.dart';
import '../../../../core/drawing/game_icon.dart';
import '../../../../core/entities/game_resource.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/paper_panel.dart';
import '../../domain/entities/store_catalog.dart';
import '../../store_controller.dart';
import '../../store_di.dart';
import 'offer_banner.dart';
import 'purchase_flow.dart';
import 'store_labels.dart';
import 'store_parts.dart';

/// Sáu gói ngọc, mỗi gói nhân đôi lần đầu.
class JadeTab extends ConsumerWidget {
  const JadeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rights = ref.watch(storeRightsProvider);
    final packs = rights.catalog.of(ProductKind.jade).toList();
    final income = rights.catalog.incomePack;
    final waiting = rights.packWaiting;
    final hasIncome = rights.packDaysLeft > 0;
    return Column(
      children: [
        PaperPanel(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              for (var row = 0; row < packs.length; row += 2)
                Padding(
                  padding: EdgeInsets.only(top: row == 0 ? 0 : 10),
                  child: Row(
                    children: [
                      for (final (index, pack)
                          in packs.skip(row).take(2).indexed) ...[
                        if (index > 0) const SizedBox(width: 10),
                        Expanded(
                          child: _JadePack(
                            pack,
                            isDouble: rights.doubles(pack),
                            onTap: () =>
                                unawaited(buyProduct(context, ref, pack)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              const StoreNote(StoreStrings.jadeRule),
            ],
          ),
        ),
        const SizedBox(height: 12),
        OfferBanner(
          income,
          title: StoreStrings.incomeTitle(productName(income)),
          lines: productLines(income, rights.catalog),
          note: StoreStrings.incomeNote,
          color: const Color(0xFF6B4A1F),
          status: hasIncome ? StoreStrings.daysLeft(rights.packDaysLeft) : null,
          onBuy: () => unawaited(buyProduct(context, ref, income)),
          claimLabel: waiting > 0
              ? StoreStrings.claimDays(waiting)
              : hasIncome
              ? StoreStrings.claimedToday
              : null,
          onClaim: waiting == 0
              ? null
              : () => showClaimed(
                  context,
                  ref,
                  ref.read(storeControllerProvider).claimIncomePack(),
                ),
        ),
        StoreLink(
          StoreStrings.limits,
          onTap: () =>
              unawaited(Navigator.pushNamed(context, AppRoutes.storeLimit)),
        ),
      ],
    );
  }
}

class _JadePack extends StatelessWidget {
  const _JadePack(this.pack, {required this.isDouble, required this.onTap});

  final StoreProduct pack;
  final bool isDouble;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final jade = pack.reward.resources[GameResource.jade];
    final price = StoreStrings.price(pack.price);
    return GameTap(
      onTap: onTap,
      label: [
        productName(pack),
        if (isDouble) StoreStrings.firstDouble,
        if (pack.incomeHours > 0) StoreStrings.incomeTag(pack.incomeHours),
        price,
      ].join(', '),
      child: Container(
        height: 126,
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.ink, width: 2),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF24504C), AppColors.deepTeal],
          ),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 22,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  isDouble
                      ? const _Tag(StoreStrings.firstDouble, AppColors.red)
                      : const SizedBox.shrink(),
                  if (pack.incomeHours > 0)
                    _Tag(
                      StoreStrings.incomeTag(pack.incomeHours),
                      const Color(0xFF8A5A1E),
                    ),
                ],
              ),
            ),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const GameIconView(GameIcon.jade, size: 32),
                  const SizedBox(width: 6),
                  Text(
                    formatThousands(jade),
                    style: AppTextStyles.display(
                      27,
                      color: AppColors.textOnDark,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 22,
              child: isDouble
                  ? Text(
                      StoreStrings.bonusJade(jade),
                      style: AppTextStyles.body.copyWith(
                        fontSize: 14,
                        color: const Color(0xFFBFE0CF),
                      ),
                    )
                  : null,
            ),
            Container(
              height: 32,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFE9C878), Color(0xFFB98A3E)],
                ),
              ),
              child: Text(price, style: AppTextStyles.display(19)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    color: color,
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: Text(
      text,
      style: AppTextStyles.body.copyWith(
        fontSize: 14,
        color: AppColors.textOnDark,
      ),
    ),
  );
}
