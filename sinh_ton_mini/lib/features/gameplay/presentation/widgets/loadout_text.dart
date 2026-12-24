import '../../../../core/constants/app_strings.dart';
import '../../domain/entities/combat_stats.dart';
import '../../domain/entities/item.dart';
import '../../domain/entities/stat_type.dart';
import '../../domain/entities/weapon.dart';
import 'stat_format.dart';

/// Chữ mô tả vũ khí và đồ, dùng chung cho các màn trong ván.
extension WeaponText on Weapon {
  String get name => AppStrings.weaponName(type.name);
  String get nameWithTier => AppStrings.nameWithTier(name, tier.index);
  String get group => AppStrings.weaponGroup(spec.group.name);

  /// Luôn có ít nhất một chữ số lẻ để sáu thẻ dễ so nhau: "1,0", "0,55".
  String get intervalText => spec.interval
      .toStringAsFixed(2)
      .replaceFirst(RegExp(r'0$'), '')
      .replaceFirst('.', ',');

  /// "12" hoặc "6 × 4" khi một phát có nhiều viên. Theo sát thương gốc của bậc.
  String get damageText {
    final damage = formatNumber(baseDamage);
    return spec.pellets == 1 ? damage : '$damage × ${spec.pellets}';
  }
}

extension ItemText on Item {
  String get name => AppStrings.itemName(type.name);

  String get plusText => _describe(stats, (amount) => amount > 0);
  String get minusText => _describe(stats, (amount) => amount < 0);

  static String _describe(
    Map<StatType, double> stats,
    bool Function(double) test,
  ) => [
    for (final MapEntry(key: stat, value: amount) in stats.entries)
      if (test(amount))
        '${formatStatChange(stat, amount)} '
            '${AppStrings.statName(stat.name).toLowerCase()}',
  ].join(', ');
}

/// Giá trị đang có của một chỉ số ở màn Chỉ số và đồ.
String describeStat(CombatStats stats, StatType stat) => switch (stat) {
  StatType.maxHp => '${stats.maxHp}',
  StatType.armor => formatNumber(stats[stat]).replaceFirst('-', '−'),
  _ => formatStatChange(stat, stats[stat]),
};
