import 'package:material_ui/material_ui.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../../../core/constants/app_strings.dart';
import '../../../../../core/widgets/game_icon.dart';
import '../../../domain/entities/tier.dart';
import '../../../domain/shop.dart';
import '../loadout_text.dart';

/// Một ô hàng: thông tin món, nút mua và nút giữ.
class OfferCard extends StatelessWidget {
  const OfferCard({
    required this.offer,
    required this.canAfford,
    required this.onBuy,
    required this.onToggleHeld,
    super.key,
  });

  final ShopOffer offer;
  final bool canAfford;
  final VoidCallback onBuy;
  final VoidCallback onToggleHeld;

  @override
  Widget build(BuildContext context) {
    final (Enum type, Tier tier, String name, String kind) = switch (offer) {
      WeaponOffer(:final weapon) => (
        weapon.type,
        weapon.tier,
        weapon.name,
        weapon.group,
      ),
      ItemOffer(:final item) => (
        item.type,
        item.tier,
        item.name,
        AppStrings.itemKind,
      ),
    };
    final color = AppColors.tiers[tier.index];
    return _CardFrame(
      color: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GameIcon(type, size: 44),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 16,
                        height: 1.15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      AppStrings.withTier(kind, tier.index),
                      style: TextStyle(color: color, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ..._details(),
          const Spacer(),
          const SizedBox(height: 6),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: _BuyButton(
                  price: offer.price,
                  canAfford: canAfford,
                  onPressed: onBuy,
                ),
              ),
              _HoldButton(isHeld: offer.isHeld, onPressed: onToggleHeld),
            ],
          ),
        ],
      ),
    );
  }

  List<Widget> _details() {
    Text line(String text, Color color) =>
        Text(text, style: TextStyle(color: color, fontSize: 13, height: 1.25));
    return switch (offer) {
      WeaponOffer(:final weapon) => [
        line(AppStrings.damageLine(weapon.damageText), AppColors.plus),
        line(AppStrings.weaponTrait(weapon.type.name), AppColors.textMuted),
      ],
      ItemOffer(:final item) => [
        line(item.plusText, AppColors.plus),
        if (item.minusText.isNotEmpty) line(item.minusText, AppColors.minus),
      ],
    };
  }
}

/// Ô của món đã mua.
class SoldCard extends StatelessWidget {
  const SoldCard({super.key});

  @override
  Widget build(BuildContext context) {
    return const Opacity(
      opacity: 0.4,
      child: _CardFrame(
        color: AppColors.line,
        child: Center(
          child: Text(
            AppStrings.bought,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }
}

class _CardFrame extends StatelessWidget {
  const _CardFrame({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 172),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color, width: 3),
      ),
      child: child,
    );
  }
}

/// Vẫn bấm được khi thiếu ngọc, để người chơi biết vì sao chưa mua được.
class _BuyButton extends StatelessWidget {
  const _BuyButton({
    required this.price,
    required this.canAfford,
    required this.onPressed,
  });

  final int price;
  final bool canAfford;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        minimumSize: const Size(44, 44),
        padding: const EdgeInsets.symmetric(horizontal: 4),
        backgroundColor: canAfford ? AppColors.primary : AppColors.line,
        foregroundColor: canAfford ? AppColors.background : AppColors.text,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          AppStrings.gems(price),
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}

class _HoldButton extends StatelessWidget {
  const _HoldButton({required this.isHeld, required this.onPressed});

  final bool isHeld;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final color = isHeld ? AppColors.primary : AppColors.textDim;
    return SizedBox.square(
      dimension: 44,
      child: IconButton(
        onPressed: onPressed,
        tooltip: isHeld ? AppStrings.release : AppStrings.hold,
        padding: EdgeInsets.zero,
        icon: Icon(
          isHeld ? Icons.lock_rounded : Icons.lock_open_rounded,
          color: color,
          size: 20,
        ),
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: BorderSide(color: color, width: 2),
          ),
        ),
      ),
    );
  }
}
