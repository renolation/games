import 'dart:math' as math;

import '../../progression/domain/entities/skin.dart';
import 'entities/adventure_map.dart';
import 'entities/character_bonus.dart';
import 'entities/enemy_type.dart';
import 'entities/item.dart';
import 'entities/stat_type.dart';
import 'entities/tier.dart';
import 'entities/weapon.dart';
import 'tier_odds.dart';

/// Mọi con số gameplay nằm ở đây; component không được viết cứng số liệu.
/// Đơn vị độ dài là pixel logic, thời gian là giây.
abstract final class Balance {
  /// Sân đấu là hình vuông, góc trên trái ở (0, 0).
  static const arenaSize = 1600.0;

  /// Phần sân luôn nhìn thấy trọn vẹn, để máy nào cũng thấy địch từ khoảng
  /// cách tương đương.
  static const viewWidth = 390.0;
  static const viewHeight = 844.0;

  static const playerHp = 100;
  static const playerRadius = 22.0;
  static const playerSpeed = 140.0;
  static const hitInvulnerability = 0.5;

  /// Cỡ vẽ ảnh skin; va chạm vẫn theo bán kính, không theo ảnh.
  static const characterWidth = 54.0;
  static const characterHeight = 64.0;
  static const bulletWidth = 45.0;
  static const bulletHeight = 24.0;

  /// Số liệu hoạt ảnh nhân vật (dáng chạy, bụi, bóng) nằm ở
  /// `domain/rig/anim_spec.dart`; các hiệu ứng khác dưới đây.

  /// Rung màn hình (chỉ hình): biên độ px và thời gian tắt dần.
  static const shakeHit = 4.0; // người chơi trúng đòn
  static const shakeSlam = 10.0; // trùm dậm xuống
  static const shakeBomb = 7.0; // trái nổ lớn
  static const shakeDuration = 0.22;

  // Hiệu ứng quái chết, ngọc nảy/hút và chữ số sát thương nằm ở anim_spec.dart.

  /// Trùm xuất hiện: cú zoom nhẹ rồi giãn ra (chỉ hình).
  static const bossIntroZoom = 0.15; // zoom thêm tối đa
  static const bossIntroTime = 0.7; // giây giãn về bình thường

  /// Radian mỗi giây, cho loại đạn tự xoay.
  static const bulletSpinSpeed = 15.0;

  /// Viên ngọc lọt vào bán kính này thì bay về phía người chơi.
  static const magnetRadius = 70.0;
  static const gemSpeed = 360.0;

  static const bulletSpeed = 420.0;
  static const bulletRadius = 5.0;
  static const maxPlayerBullets = 120;

  /// Đạn trượt mục tiêu bay quá tầm bắn thêm một đoạn rồi biến mất.
  static const bulletTravelPerRange = 1.5;

  static const enemies = {
    EnemyType.slime: EnemyStats(
      hp: 20,
      speed: 60,
      damage: 10,
      radius: 16,
      gems: 2,
      imageWidth: 44,
      attack: EnemyAttack(
        damage: 6,
        interval: 3.5,
        range: 180,
        speed: 130,
        radius: 7,
      ),
    ),
    EnemyType.bat: EnemyStats(
      hp: 12,
      speed: 110,
      damage: 8,
      radius: 14,
      gems: 2,
      imageWidth: 52,
      attack: EnemyAttack(
        damage: 5,
        interval: 2.8,
        range: 200,
        speed: 190,
        radius: 8,
      ),
    ),
    EnemyType.giant: EnemyStats(
      hp: 80,
      speed: 40,
      damage: 20,
      radius: 26,
      gems: 8,
      imageWidth: 72,
      attack: EnemyAttack(
        damage: 14,
        interval: 4.0,
        range: 260,
        speed: 110,
        radius: 12,
      ),
    ),
    // Quái riêng bản đồ 2–5. Số liệu khởi đầu, chỉnh sau khi chơi thử. Đòn bắn
    // chỉ dùng cho con có bắn (Sứa Độc); con cận chiến vẫn khai báo để đủ field.
    EnemyType.durianBomb: EnemyStats(
      hp: 42,
      speed: 58,
      damage: 18,
      radius: 18,
      gems: 4,
      imageWidth: 56,
      attack: EnemyAttack(
        damage: 0,
        interval: 99,
        range: 0,
        speed: 1,
        radius: 1,
      ),
    ),
    EnemyType.crazyBike: EnemyStats(
      hp: 38,
      speed: 72,
      damage: 16,
      radius: 18,
      gems: 4,
      imageWidth: 56,
      attack: EnemyAttack(
        damage: 0,
        interval: 99,
        range: 0,
        speed: 1,
        radius: 1,
      ),
    ),
    EnemyType.poisonJelly: EnemyStats(
      hp: 30,
      speed: 48,
      damage: 10,
      radius: 16,
      gems: 4,
      imageWidth: 52,
      attack: EnemyAttack(
        damage: 8,
        interval: 3.0,
        range: 220,
        speed: 150,
        radius: 8,
      ),
    ),
    EnemyType.willOWisp: EnemyStats(
      hp: 26,
      speed: 96,
      damage: 12,
      radius: 14,
      gems: 4,
      imageWidth: 44,
      attack: EnemyAttack(
        damage: 0,
        interval: 99,
        range: 0,
        speed: 1,
        radius: 1,
      ),
    ),
  };

  /// Cao chia rộng của ảnh quái và ảnh đạn quái.
  static const enemyImageAspect = 1.05;
  static const projectileAspect = 132 / 208;
  static const projectileWidthPerRadius = 4.0;

  /// Quái đứng yên lấy đà từng này giây trước khi bắn, để người chơi kịp né.
  static const enemyWindUp = 0.4;
  static const enemyHurtTime = 0.15;
  static const maxEnemyProjectiles = 12;
  static const projectileMaxDistance = 320.0;

  static const spawnIntervalStart = 1.2;
  static const spawnIntervalEnd = 0.5;
  static const maxEnemies = 80;

  /// Số vùng nguy hiểm (mùi, vệt lửa) cùng lúc trên sân.
  static const maxHazards = 60;

  /// XP cần để từ [level] lên cấp kế tiếp.
  static int xpToNext(int level) => 8 + (level - 1) * 6;

  /// XP cần để Level người chơi đi từ [level] lên kế tiếp.
  static int playerXpToNext(int level) => 400 + (level - 1) * 200;

  // ----- Nâng cấp vĩnh viễn (6 loại, mỗi loại 5 cấp) -----
  static const permanentMaxLevel = 5;

  /// Giá cấp k của năm loại thường là `50 * k`; Giáp đắt hơn: `80 * k`.
  static const permanentCostPerLevel = 50;
  static const permanentArmorCostPerLevel = 80;

  static const permanentHpPerLevel = 10;
  static const permanentDamagePercentPerLevel = 4.0;
  static const permanentSpeedPercentPerLevel = 2.0;
  static const permanentMagnetPercentPerLevel = 8.0;
  static const permanentStartGemsPerLevel = 5;
  static const permanentArmorPerLevel = 1;

  static const reviveHpRatio = 0.5;
  static const reviveInvulnerability = 2.0;
  static const revivePushRadius = 200.0;

  static const scorePerKill = 10;
  static const scorePerSecond = 5;
  static const scorePerCoin = 50;

  static const waveSeconds = [20, 25, 30, 35, 40, 45, 45, 50, 50, 60];
  static const waveCount = 10;

  /// Chế độ Phiêu lưu: số bản đồ, mỗi bản đồ có [waveCount] màn.
  static const mapCount = 5;

  /// Hệ số máu, sát thương và máu trùm của từng bản đồ. Bản đồ 1 dùng hệ số
  /// 1,0 và máu trùm như hằng số [boss], nên giữ y như chế độ đợt quái.
  static const adventureMaps = <AdventureMap>[
    AdventureMap(index: 0, hpFactor: 1.0, damageFactor: 1.0, bossHp: 4500),
    AdventureMap(
      index: 1,
      hpFactor: 1.1,
      damageFactor: 1.08,
      bossHp: 5200,
      specialEnemy: EnemyType.durianBomb,
    ),
    AdventureMap(
      index: 2,
      hpFactor: 1.2,
      damageFactor: 1.16,
      bossHp: 6000,
      specialEnemy: EnemyType.crazyBike,
    ),
    AdventureMap(
      index: 3,
      hpFactor: 1.3,
      damageFactor: 1.24,
      bossHp: 6800,
      specialEnemy: EnemyType.poisonJelly,
    ),
    AdventureMap(
      index: 4,
      hpFactor: 1.4,
      damageFactor: 1.32,
      bossHp: 7600,
      specialEnemy: EnemyType.willOWisp,
    ),
  ];

  /// Quái riêng của bản đồ xuất hiện từ màn này.
  static const specialEnemyFromWave = 3;

  /// Ảnh trùm theo thứ tự bản đồ. Vương miện vẽ sẵn trong ảnh.
  static const bossAssets = [
    'assets/bosses/snail_king.png',
    'assets/bosses/durian_king.png',
    'assets/bosses/bus.png',
    'assets/bosses/serpent.png',
    'assets/bosses/ogre.png',
  ];

  /// Cao chia rộng của ảnh trùm (660x750).
  static const bossImageAspect = 750 / 660;

  /// Ảnh nền sân lát lặp theo thứ tự bản đồ (600x600, vẽ ở cỡ 300x300).
  static const groundAssets = [
    'assets/maps/rice_field_ground.png',
    'assets/maps/durian_garden_ground.png',
    'assets/maps/old_quarter_ground.png',
    'assets/maps/island_bay_ground.png',
    'assets/maps/ogre_forest_ground.png',
  ];

  /// Cạnh một ô nền khi vẽ.
  static const groundTile = 300.0;

  /// Ảnh cảnh đầu màn chọn bản đồ theo thứ tự bản đồ (1170x474).
  static const sceneAssets = [
    'assets/maps/rice_field_scene.png',
    'assets/maps/durian_garden_scene.png',
    'assets/maps/old_quarter_scene.png',
    'assets/maps/island_bay_scene.png',
    'assets/maps/ogre_forest_scene.png',
  ];

  // ----- Hành vi riêng của quái bản đồ 2–5 -----

  /// Sầu Riêng Nổ: tới sát người chơi thì nổ thay vì chạm đòn thường, gây sát
  /// thương trong [durianExplodeRadius] rồi để lại mùi hại trong [smellDuration]
  /// giây. Tầm kích nổ tính từ tâm tới tâm người chơi.
  static const durianTriggerRange = 48.0;
  static const durianExplodeRadius = 92.0;
  static const durianExplodeDamage = 24.0;
  static const smellDuration = 2.0;
  static const smellRadius = 70.0;
  static const smellDamagePerSecond = 7.0;

  /// Xe Máy Điên: khi người chơi vào [bikeTriggerRange] thì rồ ga [bikeWindup]
  /// giây (đứng yên, hiện vẻ lấy đà) rồi lao thẳng theo hướng đã nhắm trong
  /// [bikeChargeDuration] giây, sau đó nghỉ [bikeChargeCooldown] giây.
  static const bikeTriggerRange = 300.0;
  static const bikeWindup = 0.55;
  static const bikeChargeSpeed = 320.0;
  static const bikeChargeDuration = 0.7;
  static const bikeChargeCooldown = 2.4;

  /// Sứa Độc: đạn trúng thì người chơi chỉ còn [jellySlowFactor] tốc độ trong
  /// [jellySlowDuration] giây.
  static const jellySlowFactor = 0.7;
  static const jellySlowDuration = 1.5;

  /// Ma Trơi: cứ [wispDropInterval] giây để lại một vệt lửa xanh cháy
  /// [wispFireDuration] giây.
  static const wispDropInterval = 0.32;
  static const wispFireRadius = 28.0;
  static const wispFireDamagePerSecond = 8.0;
  static const wispFireDuration = 3.0;
  static const enemyFromWave = {
    EnemyType.slime: 1,
    EnemyType.bat: 4,
    EnemyType.giant: 6,
  };
  static const enemyShootsFromWave = {
    EnemyType.slime: 3,
    EnemyType.bat: 5,
    EnemyType.giant: 7,
    EnemyType.poisonJelly: specialEnemyFromWave,
  };
  static const enemyHpPercentPerWave = 20;
  static const enemyDamagePercentPerWave = 8;
  static const bossWaveSpawnInterval = 2.0;

  /// Máu và sát thương trùm không tăng theo đợt. `attack` là mỗi viên của loạt
  /// bắn tỏa tròn.
  static const boss = EnemyStats(
    hp: 4500,
    speed: 35,
    damage: 25,
    radius: 60,
    gems: 0,
    imageWidth: 184,
    attack: EnemyAttack(
      damage: 12,
      interval: bossShotInterval,
      range: projectileMaxDistance,
      speed: 130,
      radius: 7,
    ),
  );

  /// Trùm hiện ra phía trên người chơi, trong vùng nhìn.
  static const bossSpawnDistance = 240.0;
  static const bossShotInterval = 3.0;
  static const bossShotCount = 8;
  static const maxBossProjectiles = 16;
  static const bossJumpInterval = 6.0;
  static const bossJumpWarning = 1.0;
  static const bossSlamRadius = 62.0;
  static const bossSlamDamage = 30.0;

  // ----- Chiêu riêng của trùm bản đồ 2–5 -----
  // Các trùm này vẫn bắn nhớt tỏa tròn như trùm bản đồ 1, nhưng thay cú nhảy
  // dậm bằng chiêu riêng, lặp mỗi [bossSpecialInterval] giây.
  static const bossSpecialInterval = 5.0;

  /// Vua Sầu Riêng (bản đồ 2): thả [fruitBombCount] trái quanh người chơi; mỗi
  /// trái báo trước [fruitBombWarn] giây rồi nổ, để lại mùi.
  static const fruitBombCount = 5;
  static const fruitBombSpread = 190.0;
  static const fruitBombWarn = 1.0;
  static const fruitBombRadius = 72.0;
  static const fruitBombDamage = 26.0;

  /// Xe Buýt Số 0 (bản đồ 3): lao [busChargeCount] lần, mỗi lần báo trước bằng
  /// vệt đỏ [busWarn] giây rồi lao [busChargeDuration] giây.
  static const busChargeCount = 3;
  static const busWarn = 0.7;
  static const busChargeSpeed = 360.0;
  static const busChargeDuration = 0.65;
  static const busChargeGap = 0.4;
  static const busChargeReach = 240.0;
  static const busChargeWidth = 96.0;

  /// Thuồng Luồng (bản đồ 4): phun [waterOrbCount] cầu nước lớn dần bay ngang
  /// sân, gây hại khi người chơi đứng trong.
  static const waterOrbCount = 3;
  static const waterOrbSpeed = 95.0;
  static const waterOrbStartRadius = 22.0;
  static const waterOrbGrowth = 34.0;
  static const waterOrbMaxRadius = 150.0;
  static const waterOrbLife = 3.0;
  static const waterOrbDamagePerSecond = 14.0;

  /// Chằn Tinh (bản đồ 5): quét lửa thành [fireSweepZones] vùng theo một cung,
  /// thả lần lượt cách nhau [fireSweepStep] giây.
  static const fireSweepZones = 7;
  static const fireSweepArc = math.pi;
  static const fireSweepStep = 0.16;
  static const fireSweepReach = 210.0;
  static const fireSweepRadius = 62.0;
  static const fireSweepDamagePerSecond = 12.0;
  static const fireSweepDuration = 1.6;

  static const characters = <Skin, CharacterBonus>{
    Skin.chicken: CharacterBonus(stats: {StatType.maxHp: 10}),
    Skin.ninjaCat: CharacterBonus(
      stats: {StatType.moveSpeed: 15, StatType.maxHp: -15},
    ),
    Skin.robot: CharacterBonus(
      stats: {StatType.armor: 4, StatType.moveSpeed: -10},
    ),
    Skin.witch: CharacterBonus(
      groupDamage: {
        WeaponGroup.magic: 25,
        WeaponGroup.gun: -15,
        WeaponGroup.thrown: -15,
        WeaponGroup.melee: -15,
      },
    ),
    Skin.astronaut: CharacterBonus(
      stats: {StatType.magnet: 40, StatType.damage: -10},
    ),
    Skin.fireFox: CharacterBonus(
      stats: {StatType.damage: 15, StatType.armor: -3},
    ),
    Skin.penguin: CharacterBonus(
      stats: {StatType.fireRate: -10},
      enemySlowPercent: 8,
    ),
    Skin.toxicFrog: CharacterBonus(
      stats: {StatType.maxHp: -20},
      healEverySeconds: 3,
    ),
    Skin.knight: CharacterBonus(
      stats: {StatType.range: -20},
      groupDamage: {WeaponGroup.melee: 30},
    ),
    Skin.thunderBunny: CharacterBonus(
      stats: {StatType.crit: 12, StatType.maxHp: -15},
    ),
  };

  static const videoGems = 35;
  static const videoCoins = 20;

  /// Thưởng ngọc khi qua một màn (đợt 1–9 được dọn). Chỉ là tiền mua hàng,
  /// không cộng XP.
  static const levelClearGems = 10;

  static const upgradeCardCount = 4;

  /// Mức cộng ở Bậc I đến IV.
  static const upgradeAmounts = <StatType, List<double>>{
    StatType.maxHp: [10, 15, 20, 30],
    StatType.regen: [1, 2, 3, 4],
    StatType.armor: [1, 2, 3, 4],
    StatType.dodge: [2, 3, 4, 6],
    StatType.lifesteal: [1, 2, 3, 4],
    StatType.damage: [5, 8, 12, 18],
    StatType.fireRate: [5, 8, 12, 18],
    StatType.crit: [3, 5, 7, 10],
    StatType.range: [5, 8, 12, 16],
    StatType.moveSpeed: [3, 5, 7, 10],
    StatType.magnet: [15, 25, 35, 50],
    StatType.gems: [5, 8, 12, 18],
  };

  /// Giới hạn tính trên tổng mọi nguồn, không riêng nâng cấp.
  static const statLimits = <StatType, double>{
    StatType.armor: 20,
    StatType.dodge: 40,
    StatType.lifesteal: 15,
    StatType.crit: 60,
    StatType.moveSpeed: 50,
  };
  static const minPercentBonus = -90.0;
  static const regenSeconds = 5.0;
  static const armorPercent = 3;
  static const critMultiplier = 2.0;

  static const upgradeTierOdds = [
    TierOdds(1, [100, 0, 0, 0]),
    TierOdds(4, [80, 20, 0, 0]),
    TierOdds(7, [60, 30, 10, 0]),
    TierOdds(11, [45, 34, 17, 4]),
    TierOdds(16, [35, 35, 22, 8]),
  ];

  /// Ở các cấp này luôn có ít nhất một thẻ từ Bậc II.
  static const guaranteedTierLevels = {5, 10, 15, 20};

  static const shopTierOdds = [
    TierOdds(1, [100, 0, 0, 0]),
    TierOdds(3, [80, 20, 0, 0]),
    TierOdds(5, [58, 32, 10, 0]),
    TierOdds(8, [42, 36, 18, 4]),
  ];

  /// Nhân vào sát thương vũ khí và điểm cộng của đồ.
  static const tierPower = {
    Tier.one: 1.0,
    Tier.two: 1.5,
    Tier.three: 2.0,
    Tier.four: 2.5,
  };
  static const tierPrice = {
    Tier.one: 1.0,
    Tier.two: 1.8,
    Tier.three: 2.6,
    Tier.four: 3.4,
  };

  static const weaponSlots = 6;
  static const sellPercent = 50;
  static const weapons = {
    WeaponType.pistol: WeaponSpec(
      group: WeaponGroup.gun,
      damage: 12,
      interval: 1.0,
      range: 220,
      price: 27,
    ),
    WeaponType.shotgun: WeaponSpec(
      group: WeaponGroup.gun,
      damage: 6,
      interval: 1.5,
      range: 150,
      price: 32,
      pellets: 4,
    ),
    WeaponType.crossbow: WeaponSpec(
      group: WeaponGroup.thrown,
      damage: 18,
      interval: 1.4,
      range: 280,
      price: 34,
      pierce: 2,
    ),
    WeaponType.dart: WeaponSpec(
      group: WeaponGroup.thrown,
      damage: 7,
      interval: 0.55,
      range: 200,
      price: 23,
    ),
    WeaponType.lightningStaff: WeaponSpec(
      group: WeaponGroup.magic,
      damage: 10,
      interval: 1.2,
      range: 210,
      price: 36,
      chain: 2,
    ),
    WeaponType.woodenSword: WeaponSpec(
      group: WeaponGroup.melee,
      damage: 20,
      interval: 1.1,
      range: 90,
      price: 31,
    ),
  };

  /// Vũ khí giống nhau bắn lệch nhau một chút, để không dồn vào một tiếng nổ.
  static const weaponStagger = 0.12;

  /// Góc giữa hai viên cạnh nhau của một phát bắn nhiều viên (radian).
  static const pelletSpread = 0.2;

  /// Sét chỉ nhảy sang quái cách con vừa trúng không quá đoạn này.
  static const chainRadius = 130.0;

  /// Nửa góc quét của vũ khí Chém (radian) và quãng đẩy lùi quái.
  static const slashHalfAngle = 1.05;
  static const knockbackDistance = 45.0;
  static const knockbackSpeed = 450.0;

  /// Số món cùng nhóm cần có và mức thưởng, xếp tăng dần. Súng cộng tầm bắn,
  /// Ném cộng chí mạng, Phép cộng sát thương Phép, Chém cộng giáp.
  static const setBonuses = <WeaponGroup, Map<int, double>>{
    WeaponGroup.gun: {2: 5, 4: 10, 6: 15},
    WeaponGroup.thrown: {2: 3, 4: 6, 6: 10},
    WeaponGroup.magic: {2: 8, 4: 16, 6: 25},
    WeaponGroup.melee: {2: 1, 4: 2, 6: 4},
  };

  static const items = {
    ItemType.bread: ItemSpec(bonus: {StatType.maxHp: 12}, price: 25),
    ItemType.chili: ItemSpec(
      bonus: {StatType.damage: 10},
      penalty: {StatType.maxHp: -5},
      price: 32,
    ),
    ItemType.flipFlops: ItemSpec(
      bonus: {StatType.moveSpeed: 8},
      penalty: {StatType.armor: -1},
      price: 22,
    ),
    ItemType.conicalHat: ItemSpec(
      bonus: {StatType.armor: 3},
      penalty: {StatType.moveSpeed: -4},
      price: 29,
    ),
    ItemType.milkCoffee: ItemSpec(
      bonus: {StatType.fireRate: 12},
      penalty: {StatType.armor: -3},
      price: 34,
    ),
    ItemType.magnet: ItemSpec(bonus: {StatType.magnet: 30}, price: 18),
  };

  static const shopSlots = 4;
  static const shopWeaponPercent = 50;
  static const rerollPriceStart = 7;
  static const rerollPriceStep = 4;

  // ----- Nhiệm vụ hằng ngày -----
  // Mỗi ngày 3 việc: một Dễ, một Vừa, một Khó; đổi lúc 0 giờ theo giờ máy.
  static const questRewardEasy = 15;
  static const questRewardMedium = 20;
  static const questRewardHard = 25;

  /// Xong cả 3 việc thì mở rương ngày: nhận thẳng, hoặc xem video để gấp đôi.
  static const dailyChestReward = 40;
  static const dailyChestVideoReward = 80;

  /// Mục tiêu của từng loại việc.
  static const questKillsTarget = 100; // Dễ: hạ quái
  static const questGemsTarget = 80; // Dễ: nhặt ngọc
  static const questLevelsTarget = 3; // Dễ: qua màn
  static const questBuyTarget = 5; // Vừa: mua món
  static const questMergeTarget = 2; // Vừa: ghép vũ khí
  static const questGroupKillsTarget = 40; // Vừa: hạ quái bằng một nhóm
  static const questBossTarget = 1; // Khó: hạ trùm
  static const questNoReviveTarget = 5; // Khó: qua màn liền không hồi sinh
  static const questInRunLevelTarget = 8; // Khó: đạt cấp trong ván

  // ----- Sao cho bản đồ -----
  // Mỗi bản đồ 3 sao, lấy riêng từng sao, giữ mãi. Đủ 15 sao được tất cả.
  static const mapStarCount = 3;

  /// Xu thưởng lần đầu lấy được sao 1, sao 2, sao 3.
  static const starRewards = [20, 30, 50];

  /// Sao 3: hạ trùm khi máu còn từ tỉ lệ này trở lên.
  static const star3HpRatio = 0.5;
}
