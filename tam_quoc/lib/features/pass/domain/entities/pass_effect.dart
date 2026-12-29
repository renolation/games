import 'pass_buff.dart';

/// Điều được và mất của một lựa chọn trong Kỳ Ngộ hay ở Thương Nhân. Số phần
/// trăm tính theo máu tối đa.
class PassEffect {
  const PassEffect({
    this.heal = 0,
    this.hurt = 0,
    this.merit = 0,
    this.revive = 0,
    this.rerolls = 0,
    this.buff,
    this.skipsBattle = false,
  });

  final int heal;

  /// Không làm ai gục.
  final int hurt;

  /// Quân công được thêm; âm là phải trả.
  final int merit;

  /// Gọi một tướng gục dậy với chừng này phần trăm máu.
  final int revive;
  final int rerolls;

  /// Được chọn một bùa từ bậc này.
  final BuffTier? buff;

  /// Trận thường kế tiếp được bỏ qua.
  final bool skipsBattle;
}

class PassEvent {
  const PassEvent({
    required this.id,
    required this.title,
    required this.text,
    required this.heroId,
    required this.options,
  });

  final String id;
  final String title;
  final String text;
  final String heroId;
  final List<({String name, PassEffect effect})> options;
}
