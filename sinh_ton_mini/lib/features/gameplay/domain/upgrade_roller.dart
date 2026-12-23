import 'dart:math';

import 'balance.dart';
import 'entities/upgrade_type.dart';

/// Chọn ngẫu nhiên các nâng cấp chưa đầy, không trùng nhau. Còn ít hơn ba loại
/// thì trả về đúng số còn lại. Các loại trong [avoid] chỉ được dùng khi không
/// còn đủ loại khác, để "đổi lựa chọn" luôn cho ra thứ mới nếu có thể.
List<UpgradeType> rollUpgrades(
  Random random,
  Map<UpgradeType, int> levels, {
  List<UpgradeType> avoid = const [],
}) {
  final open = [
    for (final type in UpgradeType.values)
      if ((levels[type] ?? 0) < Balance.maxUpgradeLevel(type)) type,
  ]..shuffle(random);
  return [
    ...open.where((type) => !avoid.contains(type)),
    ...open.where(avoid.contains),
  ].take(Balance.upgradeChoices).toList(growable: false);
}
