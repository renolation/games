/// Số liệu hoạt ảnh (thời lượng, biên độ, mốc) gom về một chỗ, tách khỏi
/// `balance.dart` vốn giữ số liệu luật chơi. Lấy từ bản mẫu đã duyệt trên canvas
/// (trang "Sinh tồn mini · Phiêu lưu"). Chỉ ảnh hưởng phần nhìn.
abstract final class AnimSpec {
  // ----- Dáng đi / chạy / đứng yên -----
  /// Chu kỳ một bước: đi chậm, chạy, và nhịp đứng yên (giây).
  static const walkD = 0.68;
  static const runD = 0.44;
  static const idleD = 2.2;

  /// Kéo cần dưới ngưỡng này thì đi chậm, từ đây trở lên thì chạy (0..1).
  static const runThreshold = 0.5;

  /// Mốc bàn chân (pct 0..1, dời x, dời y, xoay độ), nội suy tuyến tính ("đều").
  /// footR dùng cùng bảng, lệch nửa chu kỳ.
  static const footKeys = <(double, double, double, double)>[
    (0.0, 12, 0, 0),
    (0.5, -10, 0, 0),
    (0.62, -9, -12, 24),
    (0.8, 4, -17, -6),
    (1.0, 12, 0, 0),
  ];

  /// Thân khi di chuyển: chu kỳ D/2, mềm. Mốc đầu/cuối và mốc giữa.
  static const bodyMoveYEnd = 1.0, bodyMoveYMid = -9.0;
  static const bodyMoveRot = 5.0;
  static const bodyMoveSxEnd = 1.03, bodyMoveSyEnd = 0.965;
  static const bodyMoveSxMid = 0.985, bodyMoveSyMid = 1.025;

  /// Tay vung qua lại (xoay độ); armR ngược pha armL, cùng biên.
  static const armMin = -24.0, armMax = 26.0;

  /// Khớp nhún "hop": chu kỳ D/2, mềm, sớm 0,05 giây.
  static const hopYEnd = 2.0, hopYMid = -7.0, hopRotMid = -3.0;
  static const hopLeadSeconds = 0.05;

  /// Khớp nhún phụ "hop2": chu kỳ D/2, mềm.
  static const hop2YEnd = 1.0, hop2YMid = -4.0;

  /// Lắc thân phụ (xoay độ).
  static const swayMin = -9.0, swayMax = 7.0;

  /// Váy nghiêng ngang (skewX độ).
  static const skirtMin = 9.0, skirtMax = -3.0;

  /// Đuôi ve vẩy (xoay độ).
  static const wagMin = -13.0, wagMax = 1.0;

  /// Dùi trống trái/phải (xoay độ), easeIn, drumR ngược pha.
  static const drumLMin = -34.0, drumLMax = 6.0;
  static const drumRMin = -6.0, drumRMax = 34.0;

  // Đứng yên (mục 12): thân co giãn nhẹ, hop thở, sway và wag đung đưa chậm.
  static const idleBodySx = 1.02, idleBodySy = 0.97;
  static const idleHopPeak = 2.5;
  static const idleSwayMin = -3.0, idleSwayMax = 3.0;
  static const idleWagMin = -4.0, idleWagMax = 4.0;

  // ----- Bụi và bóng dưới chân -----
  static const dustCount = 3;
  static const dustRadius = 8.0;
  static const dustOriginX = -30.0, dustOriginY = 80.0; // viewBox
  static const dustToX = -34.0, dustToY = -12.0; // dời tương đối
  static const dustScaleStart = 0.4, dustScaleEnd = 1.5;
  static const dustAlphaStart = 0.6;
  static const shadowWidth = 42.0, shadowHeight = 9.0; // viewBox
  static const shadowAlpha = 0.35;
  static const shadowSquash = 0.84; // co nhỏ nhất theo D/2

  // ----- Anim 1: khai hỏa -----
  /// Vũ khí lùi và xoay rồi về chỗ trong [recoilTime]; chớp nòng [muzzleFlashTime].
  static const weaponRecoil = 9.0; // px giật lùi theo hướng bắn
  static const weaponRecoilRotDeg = -14.0;
  static const recoilTime = 0.3;
  static const muzzleFlashTime = 0.1;

  // ----- Anim 2: trúng đòn (chỉ hình, vị trí thật không đổi) -----
  static const hitFlash = 0.45; // giây chớp trắng và giật lùi
  static const hitKnockback = 14.0; // px giật lùi hình
  static const hitVignette = 0.45; // giây viền đỏ mép màn
  static const hitVignetteColor = 0xFFFF3B5C;
}
