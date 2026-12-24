import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_strings.dart';
import '../../../../../core/widgets/link_button.dart';
import '../../../../../core/widgets/menu_button.dart';
import '../../../../../core/widgets/menu_layout.dart';
import '../../../../../core/widgets/screen_title.dart';
import '../../../../ads/ads_di.dart';
import '../../../domain/balance.dart';
import '../../../domain/entities/run_state.dart';
import '../../../domain/shop.dart';
import '../../providers/run_notifier.dart';
import '../../screens/loadout_screen.dart';
import '../../screens/odds_screen.dart';
import '../gem_pill.dart';
import '../loadout_text.dart';
import '../reward_button.dart';
import 'offer_card.dart';
import 'weapon_slots.dart';

/// Cửa hàng giữa hai đợt.
class ShopOverlay extends ConsumerStatefulWidget {
  const ShopOverlay({super.key});

  @override
  ConsumerState<ShopOverlay> createState() => _ShopOverlayState();
}

class _ShopOverlayState extends ConsumerState<ShopOverlay> {
  /// Kết quả của thao tác gần nhất, hoặc lời nhắc cách dùng.
  String _hint = AppStrings.shopHint;

  RunNotifier get _run => ref.read(runProvider.notifier);
  RunState get _state => ref.read(runProvider);

  void _say(String hint) => setState(() => _hint = hint);

  void _buy(int slot, ShopOffer offer) {
    final before = _state;
    final name = switch (offer) {
      WeaponOffer(:final weapon) => weapon.name,
      ItemOffer(:final item) => item.name,
    };
    if (!_run.buy(slot)) {
      return _say(
        offer.price > before.wallet.gems
            ? ref.read(adStatusProvider).rewardedReady
                  ? AppStrings.cannotAfford(Balance.videoGems)
                  : AppStrings.notEnoughGems
            : AppStrings.slotsFull,
      );
    }
    final merged =
        offer is WeaponOffer &&
        _state.loadout.weapons.length == before.loadout.weapons.length;
    _say(
      merged ? AppStrings.boughtAndMerged(name) : AppStrings.boughtItem(name),
    );
  }

  void _toggleHeld(int slot, ShopOffer offer) {
    _run.toggleHeld(slot);
    _say(offer.isHeld ? AppStrings.unheld : AppStrings.held);
  }

  void _reroll() {
    final canReroll = _state.shop!.canReroll;
    _say(
      _run.rerollShop()
          ? AppStrings.rerolled
          : canReroll
          ? AppStrings.cannotAffordReroll
          : AppStrings.allHeld,
    );
  }

  void _rerollFree() => _say(
    _run.rerollShopFree() ? AppStrings.rerolledFree : AppStrings.allHeld,
  );

  void _collectGems() {
    _run.collectVideoGems();
    _say(AppStrings.gotGems(Balance.videoGems));
  }

  void _merge(int index) {
    final weapon = _state.loadout.weapons[index];
    _say(
      _run.mergeWeapon(index)
          ? AppStrings.mergedInto(weapon.merged!.nameWithTier)
          : AppStrings.needsMatch(weapon.name),
    );
  }

  void _sell(int index) {
    final weapon = _state.loadout.weapons[index];
    _say(
      _run.sellWeaponAt(index)
          ? AppStrings.soldFor(weapon.name, weapon.sellPrice)
          : AppStrings.cannotSellLast,
    );
  }

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(runProvider);
    final shop = run.shop;
    // Overlay còn dựng thêm một frame sau khi rời cửa hàng để bắt đầu ván mới.
    if (shop == null) return const SizedBox.shrink();
    final gems = run.wallet.gems;
    return ColoredBox(
      color: AppColors.background,
      child: MenuLayout(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          Row(
            children: [
              const Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: ScreenTitle(
                    AppStrings.shopTitle,
                    color: AppColors.text,
                    fontSize: 28,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              GemPill(gems, fontSize: 18),
            ],
          ),
          const SizedBox(height: 12),
          for (var row = 0; row < shop.offers.length; row += 2) ...[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  for (var slot = row; slot < row + 2; slot++)
                    Expanded(
                      child: switch (shop.offers[slot]) {
                        final offer? => OfferCard(
                          offer: offer,
                          canAfford: offer.price <= gems,
                          onBuy: () => _buy(slot, offer),
                          onToggleHeld: () => _toggleHeld(slot, offer),
                        ),
                        null => const SoldCard(),
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Expanded(
                child: MenuButton(
                  label: AppStrings.reroll,
                  subtitle: AppStrings.gems(shop.rerollPrice),
                  onPressed: _reroll,
                ),
              ),
              Expanded(
                flex: 2,
                // Đang giữ cả 4 món thì xem video cũng không đổi được gì.
                child: shop.canReroll
                    ? RewardButton(
                        label: AppStrings.freeReroll,
                        subtitle: AppStrings.freeRerollNote,
                        onEarned: _rerollFree,
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: RewardButton(
                  label: AppStrings.gainGems(Balance.videoGems),
                  height: 48,
                  onEarned: _collectGems,
                ),
              ),
              Expanded(
                flex: 2,
                child: LinkButton(
                  AppStrings.oddsLink,
                  onPressed: () => OddsScreen.open(context, OddsTab.shop),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.weaponCount(
                    run.loadout.weapons.length,
                    Balance.weaponSlots,
                  ),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              LinkButton(
                AppStrings.statsLink,
                onPressed: () => LoadoutScreen.open(context),
              ),
            ],
          ),
          WeaponSlots(loadout: run.loadout, onMerge: _merge, onSell: _sell),
          const SizedBox(height: 8),
          Semantics(
            liveRegion: true,
            child: Text(
              _hint,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ),
          const Spacer(),
          const SizedBox(height: 8),
          MenuButton(
            label: AppStrings.enterWave(run.wave + 1),
            isPrimary: true,
            height: 64,
            onPressed: _run.leaveShop,
          ),
        ],
      ),
    );
  }
}
