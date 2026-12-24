import '../balance.dart';
import 'stat_type.dart';
import 'tier.dart';

/// Một thẻ ở màn Lên cấp.
class UpgradeCard {
  const UpgradeCard(this.stat, this.tier);

  final StatType stat;
  final Tier tier;

  double get amount => Balance.upgradeAmounts[stat]![tier.index];

  @override
  bool operator ==(Object other) =>
      other is UpgradeCard && other.stat == stat && other.tier == tier;

  @override
  int get hashCode => Object.hash(stat, tier);

  @override
  String toString() => 'UpgradeCard(${stat.name}, ${tier.name})';
}
