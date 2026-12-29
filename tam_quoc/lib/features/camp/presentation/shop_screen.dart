import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/time/game_day.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/every_second.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/not_enough_popup.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_tabs.dart';
import '../../../core/widgets/resource_sources.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../inventory/inventory_di.dart';
import '../camp_di.dart';
import '../domain/entities/camp.dart';
import '../domain/entities/shop_stock.dart';

/// Cửa Hàng: đổi vàng, ngọc trong game lấy đồ. Mỗi món một lần mỗi ngày.
class ShopScreen extends ConsumerStatefulWidget {
  const ShopScreen({super.key});

  @override
  ConsumerState<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends ConsumerState<ShopScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final offers = ref.watch(shopShelvesProvider)[_tab];
    final clock = ref.watch(clockProvider);
    return GameScaffold(
      background: GameBackground.room,
      header: ScreenTitleBar(
        AppStrings.building(Building.shop.name),
        trailing: const [MoneyChips()],
      ),
      bottom: BackFooter(
        actions: [
          GameButton(
            AppStrings.build,
            style: GameButtonStyle.teal,
            width: 150,
            onPressed: () => unawaited(
              Navigator.pushNamed(
                context,
                AppRoutes.building,
                arguments: Building.shop,
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Column(
          children: [
            PaperTabs(
              labels: AppStrings.shopTabs,
              current: _tab,
              onSelected: (tab) => setState(() => _tab = tab),
            ),
            Expanded(
              child: CoachTarget(
                'shop.shelf',
                child: PaperPanel(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(15, 14, 15, 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: EverySecond(
                              (_) => Text(
                                AppStrings.shopRefresh(
                                  formatCountdown(GameDay.untilNext(clock())),
                                ),
                              ),
                            ),
                          ),
                          Text(
                            AppStrings.shopOnce,
                            style: AppTextStyles.body.copyWith(
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: GridView.builder(
                          padding: EdgeInsets.zero,
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 3,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                mainAxisExtent: 152,
                              ),
                          itemCount: offers.length,
                          itemBuilder: (_, index) => CoachTarget(
                            'shop.$_tab.$index',
                            child: _OfferCard(offers[index]),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfferCard extends ConsumerWidget {
  const _OfferCard(this.offer);

  final ShopOffer offer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tile = ref.watch(rewardTilesProvider)(offer.reward).first;
    final isSold = ref.watch(isSoldProvider(offer.key));
    final MapEntry(key: money, value: price) = offer.price.entries.first;
    return GameTap(
      onTap: isSold
          ? null
          : () {
              if (ref.read(campControllerProvider).buy(offer)) {
                ref.read(gameAudioProvider).play(SoundEffect.reward);
                return showGameToast(
                  context,
                  AppStrings.bought(tile.name, tile.quantity),
                );
              }
              unawaited(
                showNotEnough(
                  context,
                  cost: offer.price,
                  wallet: ref.read(walletProvider),
                  sources: resourceSources(context, ref),
                ),
              );
            },
      label:
          '${tile.name} ${tile.quantity}, ${isSold ? AppStrings.sold : '${formatThousands(price)} ${AppStrings.resource(money)}'}',
      child: Opacity(
        opacity: isSold ? 0.55 : 1,
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFFEFE4C6),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: AppColors.ink, width: 2),
          ),
          child: Column(
            children: [
              const SizedBox(height: 9),
              ItemTile.data(tile, size: 58),
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(tile.name, maxLines: 1),
                    ),
                  ),
                ),
              ),
              Container(
                height: 32,
                color: AppColors.deepTeal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (!isSold) ...[
                      GameIconView(GameIcon.of(money), size: 20),
                      const SizedBox(width: 5),
                    ],
                    Text(
                      isSold ? AppStrings.sold : formatThousands(price),
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textOnDark,
                        fontSize: 17,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
