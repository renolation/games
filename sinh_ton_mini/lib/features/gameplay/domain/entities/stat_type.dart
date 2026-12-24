/// Mười hai chỉ số trong ván, cũng là mười hai loại nâng cấp. Các chỉ số phần
/// trăm tính bằng điểm phần trăm: 5 nghĩa là 5%.
enum StatType {
  maxHp,

  /// Máu hồi mỗi `Balance.regenSeconds` giây.
  regen,
  armor,
  dodge,
  lifesteal,
  damage,
  fireRate,
  crit,
  range,
  moveSpeed,
  magnet,
  gems;

  bool get isPercent => switch (this) {
    maxHp || regen || armor => false,
    _ => true,
  };
}
