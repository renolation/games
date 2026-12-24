import '../balance.dart';

/// Ngọc và cấp trong ván. Ngọc nhặt được vừa là tiền vừa là XP; tiêu ngọc
/// không làm giảm XP.
class RunWallet {
  const RunWallet({
    this.gems = 0,
    this.level = 1,
    this.xp = 0,
    this.pendingUpgrades = 0,
    this.gemRemainder = 0,
  });

  final int gems;
  final int level;

  /// XP đã có trong cấp hiện tại.
  final int xp;

  /// Số lượt chọn nâng cấp chưa dùng.
  final int pendingUpgrades;

  /// Phần lẻ của Thêm ngọc, tính bằng phần trăm viên.
  final int gemRemainder;

  int get xpNeeded => Balance.xpToNext(level);

  /// Cấp ứng với lượt đang chọn. Lên nhiều cấp trong một đợt thì mỗi lượt dùng
  /// tỉ lệ của đúng cấp đã sinh ra nó, tính từ cấp thấp.
  int get choosingLevel => level - pendingUpgrades + 1;

  RunWallet collect(int amount, {double bonusPercent = 0}) {
    final hundredths = amount * (100 + bonusPercent.round()) + gemRemainder;
    final gained = hundredths ~/ 100;
    var newLevel = level;
    var newXp = xp + gained;
    while (newXp >= Balance.xpToNext(newLevel)) {
      newXp -= Balance.xpToNext(newLevel);
      newLevel++;
    }
    return RunWallet(
      gems: gems + gained,
      level: newLevel,
      xp: newXp,
      pendingUpgrades: pendingUpgrades + newLevel - level,
      gemRemainder: hundredths % 100,
    );
  }

  /// Ngọc chỉ là tiền, không cộng XP: từ video hoặc bán vũ khí.
  RunWallet addMoney(int amount) => _copyWith(gems: gems + amount);

  /// Trả về null khi không đủ ngọc.
  RunWallet? spend(int amount) =>
      amount > gems ? null : _copyWith(gems: gems - amount);

  /// Trả về chính nó khi không còn lượt nào.
  RunWallet useUpgrade() => pendingUpgrades == 0
      ? this
      : _copyWith(pendingUpgrades: pendingUpgrades - 1);

  RunWallet _copyWith({int? gems, int? pendingUpgrades}) => RunWallet(
    gems: gems ?? this.gems,
    level: level,
    xp: xp,
    pendingUpgrades: pendingUpgrades ?? this.pendingUpgrades,
    gemRemainder: gemRemainder,
  );

  Object get _values => (gems, level, xp, pendingUpgrades, gemRemainder);

  @override
  bool operator ==(Object other) =>
      other is RunWallet && other._values == _values;

  @override
  int get hashCode => _values.hashCode;
}
