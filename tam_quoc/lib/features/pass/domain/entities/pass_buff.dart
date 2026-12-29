import '../../../battle/domain/entities/battle_rules.dart';

enum BuffTier { common, rare, epic }

/// Một bùa có ba cấp. Nhặt trùng thì lên cấp.
class PassBuff {
  const PassBuff({
    required this.id,
    required this.name,
    required this.icon,
    required this.tier,
    required this.text,
    required this.values,
    required this.sides,
    this.healsAfterWin = false,
  });

  static const maxLevel = 3;

  final String id;
  final String name;

  /// Tên biểu tượng.
  final String icon;
  final BuffTier tier;

  /// `{v}` là chỗ điền số của cấp.
  final String text;
  final List<int> values;

  /// Luật thêm cho đội ta ở từng cấp.
  final List<SideRules> sides;

  /// Số của cấp là phần trăm máu hồi sau mỗi trận thắng.
  final bool healsAfterWin;

  String textAt(int level) => text.replaceAll('{v}', '${values[level - 1]}');
}
