/// Tên, ảnh và cấp của chúa công.
class Profile {
  const Profile({
    this.name = '',
    this.faceId = '',
    this.exp = 0,
    this.rewardedLevel = 1,
  });

  final String name;

  /// Mã tướng lấy làm ảnh đại diện.
  final String faceId;
  final int exp;

  /// Cấp đã nhận quà lên cấp.
  final int rewardedLevel;

  int get level => LordLevel.of(exp).level;

  Profile copyWith({
    String? name,
    String? faceId,
    int? exp,
    int? rewardedLevel,
  }) => Profile(
    name: name ?? this.name,
    faceId: faceId ?? this.faceId,
    exp: exp ?? this.exp,
    rewardedLevel: rewardedLevel ?? this.rewardedLevel,
  );
}

/// Cấp chúa công tính từ tổng kinh nghiệm: cấp càng cao càng cần nhiều.
abstract final class LordLevel {
  static const _base = 100;
  static const _step = 25;

  /// Kinh nghiệm để từ [level] lên cấp kế.
  static int needFor(int level) => _base + _step * (level - 1);

  static ({int level, int exp, int need}) of(int total) {
    var level = 1;
    var left = total;
    while (left >= needFor(level)) {
      left -= needFor(level);
      level++;
    }
    return (level: level, exp: left, need: needFor(level));
  }
}
