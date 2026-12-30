import '../../../../core/constants/store_strings.dart';
import '../../../../core/entities/game_resource.dart';
import '../../domain/entities/store_catalog.dart';

String productName(StoreProduct product) => switch (product.kind) {
  ProductKind.jade => StoreStrings.jade(
    product.reward.resources[GameResource.jade],
  ),
  ProductKind.monthCard => StoreStrings.monthCard,
  ProductKind.lifeCard => StoreStrings.lifeCard,
  ProductKind.fund => StoreStrings.fund,
  ProductKind.pass => StoreStrings.passPaid,
  _ => product.name ?? '',
};

/// Các dòng nói rõ mua xong được gì, với gói không chỉ là một phần quà.
List<String> productLines(StoreProduct product, StoreCatalog catalog) =>
    switch (product.kind) {
      ProductKind.monthCard => [
        ...StoreStrings.monthLines(
          product.reward.resources[GameResource.jade],
          catalog.monthCardJade,
          catalog.monthCardDays,
          catalog.monthCardIdleHours,
        ),
        ..._incomeLines(product, catalog, catalog.monthCardDays),
      ],
      ProductKind.jade when product.incomeHours > 0 => _incomeLines(
        product,
        catalog,
        catalog.incomeDays,
      ),
      ProductKind.lifeCard => StoreStrings.lifeLines(
        catalog.lifeCardJade,
        catalog.lifeCardTowerTurns,
      ),
      ProductKind.fund => [StoreStrings.fundLine(fundTotal(catalog))],
      ProductKind.pass => [StoreStrings.passRule],
      _ => const [],
    };

List<String> _incomeLines(
  StoreProduct product,
  StoreCatalog catalog,
  int days,
) => [
  StoreStrings.incomeLine(product.incomeHours, days),
  StoreStrings.incomeAgain,
  StoreStrings.incomeBoth(
    catalog.only(ProductKind.monthCard).incomeHours +
        catalog.incomePack.incomeHours,
    productName(catalog.incomePack),
  ),
];

int fundTotal(StoreCatalog catalog) => catalog.fund.fold(
  0,
  (sum, step) => sum + step.reward.resources[GameResource.jade],
);

List<String> perkLines(VipPerks perks) => [
  if (perks.freeGift > 1) StoreStrings.perkFreeGift(perks.freeGift),
  if (perks.idleHours > 0) StoreStrings.perkIdle(perks.idleHours),
  if (perks.towerTurns > 0) StoreStrings.perkTower(perks.towerTurns),
  if (perks.arenaTurns > 0) StoreStrings.perkArena(perks.arenaTurns),
  if (perks.goldPercent > 0) StoreStrings.perkGold(perks.goldPercent),
  if (perks.expPercent > 0) StoreStrings.perkExp(perks.expPercent),
  if (perks.canChooseSr) StoreStrings.perkSr,
  if (perks.canChooseSsr) StoreStrings.perkSsr,
];
