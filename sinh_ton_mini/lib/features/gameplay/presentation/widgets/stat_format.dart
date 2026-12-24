import '../../domain/entities/stat_type.dart';

/// Giá trị cộng thêm của một chỉ số, có dấu: "+8%", "−3", "+4,5%".
String formatStatChange(StatType stat, double amount) =>
    '${amount < 0 ? '−' : '+'}${formatNumber(amount.abs())}'
    '${stat.isPercent ? '%' : ''}';

/// Bỏ phần lẻ khi là số nguyên, dùng dấu phẩy thập phân của tiếng Việt.
String formatNumber(double value) {
  final rounded = value.toStringAsFixed(1);
  return rounded.endsWith('.0')
      ? rounded.substring(0, rounded.length - 2)
      : rounded.replaceFirst('.', ',');
}
