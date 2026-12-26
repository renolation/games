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

  // ----- Anim 3: số sát thương -----
  static const dmgNormalSize = 24.0;
  static const dmgCritSize = 36.0;
  static const dmgNormalColor = 0xFFF4F5FF; // trắng
  static const dmgCritColor = 0xFFFFD60A; // vàng
  static const floatRise = 28.0; // px bay lên
  static const floatLife = 1.2; // giây
  static const floatGemSize = 18.0; // chữ "+ngọc" khi nhặt
  static const floatCap = 24; // trần số chữ nổi cùng lúc
  // Phóng 0,4 → 1,3 → 1 ở hai mốc đầu đời chữ.
  static const floatScaleStart = 0.4, floatScalePeak = 1.3;
  static const floatPopIn = 0.18, floatPopSettle = 0.36;
  static const enemyJolt = 0.14; // quái giật nhẹ (phóng) khi trúng
  static const enemyJoltTime = 0.12;

  // ----- Anim 4: quái chết + ngọc nảy -----
  static const deathDuration = 0.55;
  static const deathDust = 5;
  static const deathStretchX = 0.86, deathStretchY = 1.16; // vươn
  static const deathSquashX = 1.45, deathSquashY = 0.22; // bẹp
  static const deathSquashAt = 0.45; // mốc chuyển vươn→bẹp rồi mờ
  static const gemBounce = 22.0; // px ngọc nảy lên khi rơi
  static const gemBounceTime = 0.35;

  // ----- Anim 5: ngọc hút vào người -----
  static const gemRecoilFraction = 0.18; // bật ngược 18% quãng đường
  static const gemRecoilTime = 0.12;
  static const gemShrink = 0.5; // nhỏ còn 0,5 khi tới nơi
  static const gemAccel = 1100.0; // hút nhanh dần (px/s²)
  static const playerBulge = 1.1; // phình khi nhặt ngọc
  static const playerBulgeTime = 0.18;

  // ----- Anim 6: trùm rơi xuống đáp -----
  static const bossDropTime =
      0.57; // thời gian rơi; chỉ sau đó mới ra đòn/bị đánh
  static const bossDropHeight = 260.0; // độ cao bắt đầu rơi
  static const bossDropSettle = 0.22; // cú bẹp nhẹ sau khi chạm đất (chỉ hình)
  static const bossDropShake = 0.4; // sân rung khi đáp
  static const bossSquashX = 1.22, bossSquashY = 0.76;
  static const bossDropDust = 16;

  // ----- Anim 7: lên cấp -----
  static const levelUpTime = 1.2;
  static const levelUpJump = 20.0; // nhảy lên
  static const levelUpJumpTime = 0.5; // nhịp hop ngắn trong cả hiệu ứng
  static const levelUpPetals = 6; // cánh sen hồng
  static const levelUpLeaves = 6; // lá xanh/vàng

  // ----- Anim 8: ốc trườn -----
  static const snailPeriod = 1.1; // co giãn mỗi 1,1 giây
  static const snailStretchX = 1.16, snailStretchY = 0.88;

  // ----- Anim 9: muỗi vỗ cánh -----
  static const mosqWingLMin = 14.0, mosqWingLMax = -22.0; // wingL
  static const mosqWingRMin = -14.0, mosqWingRMax = 22.0; // wingR, ngược pha
  static const mosqWingHalf = 0.09; // mỗi chiều vỗ
  static const mosqSway = 8.0; // thân chao ngang (đơn vị viewBox)
  static const mosqSwayPeriod = 1.2;

  // ----- Anim 10: xe máy rồ ga (trong lúc báo trước cú lao) -----
  static const bikeShake = 2.0; // rung ngang
  static const bikeWheelieDeg = -14.0; // bốc đầu
  static const bikeSmokePuffs = 3;

  // ----- Anim 11: sầu riêng sắp nổ -----
  static const durianPulseRange = 140.0; // bắt đầu phồng khi vào tầm này
  static const durianBulgeBase = 1.07; // phồng nhỏ nhất
  static const durianBulge = 1.32; // phồng lớn nhất ngay trước khi nổ
}
