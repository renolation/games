/// Nhân vật chơi được. Chỉ số riêng nằm trong `Balance.characters`. Xếp theo
/// Level mở tăng dần. [number] là giá trị được lưu trên máy nên không được đổi.
enum Skin {
  chicken(1, 'chicken', unlockLevel: 1),
  ninjaCat(2, 'ninja_cat', unlockLevel: 2, bulletSpins: true),
  robot(3, 'robot', unlockLevel: 4),
  witch(4, 'witch', unlockLevel: 6),
  astronaut(5, 'astronaut', unlockLevel: 8),
  fireFox(6, 'fire_fox', unlockLevel: 10),
  penguin(7, 'penguin', unlockLevel: 12),
  toxicFrog(8, 'toxic_frog', unlockLevel: 14),
  knight(9, 'knight', unlockLevel: 17),
  thunderBunny(10, 'thunder_bunny', unlockLevel: 20);

  const Skin(
    this.number,
    this.id, {
    required this.unlockLevel,
    this.bulletSpins = false,
  });

  final int number;
  final String id;
  final int unlockLevel;

  /// Đạn tự xoay tròn thay vì hướng theo đường bay.
  final bool bulletSpins;

  String get characterAsset => 'assets/skins/${id}_character.png';
  String get bulletAsset => 'assets/skins/${id}_bullet.png';

  /// Thư mục rig nhiều lớp dùng trong trận; ảnh đơn trên vẫn dùng cho menu.
  String get rigDir => 'assets/skins/rig/$id/';
  String get rigJson => '${rigDir}rig.json';

  bool isUnlockedAt(int level) => level >= unlockLevel;

  /// Skin có số [number] nếu tồn tại và đã mở ở [level], không thì Gà Chọi.
  static Skin usable(int number, {required int level}) => values.firstWhere(
    (skin) => skin.number == number && skin.isUnlockedAt(level),
    orElse: () => chicken,
  );

  /// Skin kế tiếp sẽ mở, hoặc null khi đã mở hết.
  static Skin? nextAfter(int level) =>
      values.where((skin) => !skin.isUnlockedAt(level)).firstOrNull;

  /// Skin có Level cao nhất vừa mở khi đi từ [before] lên [after].
  static Skin? newlyUnlocked({required int before, required int after}) =>
      values
          .where(
            (skin) => !skin.isUnlockedAt(before) && skin.isUnlockedAt(after),
          )
          .lastOrNull;
}
