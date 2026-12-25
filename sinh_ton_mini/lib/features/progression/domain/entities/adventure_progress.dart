import '../../../gameplay/domain/balance.dart';

/// Tiến trình mở khoá bản đồ của chế độ Phiêu lưu. Người chơi giữ lại giữa các
/// ván, cùng chỗ với xu và Level.
///
/// [unlockedMaps] là số bản đồ đã mở, luôn từ 1 tới [Balance.mapCount]. Bản đồ 1
/// luôn mở sẵn.
class AdventureProgress {
  const AdventureProgress({this.unlockedMaps = 1});

  final int unlockedMaps;

  /// Bản đồ ở [index] (đếm từ 0) đã mở để chơi chưa.
  bool isUnlocked(int index) => index >= 0 && index < unlockedMaps;

  /// Hạ trùm bản đồ [index] thì mở bản đồ kế, nếu còn và chưa mở. Hạ lại một
  /// bản đồ cũ không làm giảm số bản đồ đã mở.
  AdventureProgress clearedMap(int index) {
    final unlocked = (index + 2).clamp(1, Balance.mapCount);
    if (unlocked <= unlockedMaps) return this;
    return AdventureProgress(unlockedMaps: unlocked);
  }

  AdventureProgress copyWith({int? unlockedMaps}) =>
      AdventureProgress(unlockedMaps: unlockedMaps ?? this.unlockedMaps);

  @override
  bool operator ==(Object other) =>
      other is AdventureProgress && other.unlockedMaps == unlockedMaps;

  @override
  int get hashCode => unlockedMaps.hashCode;
}
