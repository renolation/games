/// Vài con số để người chơi nhận ra một nhân vật, không phải cả tiến trình.
class Character {
  const Character({
    required this.name,
    required this.faceId,
    required this.level,
    required this.stage,
    required this.heroes,
    required this.playedAt,
  });

  /// Rỗng khi chưa đặt tên, tức là chưa chơi gì.
  final String name;
  final String faceId;
  final int level;

  /// Ải Thường cao nhất đã qua, đếm từ 1-1.
  final int stage;
  final int heroes;
  final DateTime playedAt;

  bool get isNamed => name.isNotEmpty;
}
