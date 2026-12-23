import 'entities/enemy_type.dart';
import 'entities/upgrade_type.dart';

/// Mọi con số gameplay nằm ở đây; component không được viết cứng số liệu.
/// Đơn vị độ dài là pixel logic, thời gian là giây.
abstract final class Balance {
  static const runSeconds = 180;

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

  /// Radian mỗi giây, cho loại đạn tự xoay.
  static const bulletSpinSpeed = 15.0;

  /// Viên XP lọt vào bán kính này thì bay về phía người chơi.
  static const magnetRadius = 60.0;
  static const xpOrbSpeed = 360.0;

  static const fireRange = 220.0;
  static const fireInterval = 0.8;
  static const bulletDamage = 10.0;
  static const bulletSpeed = 420.0;
  static const bulletRadius = 5.0;

  /// Đạn trượt mục tiêu bay thêm một đoạn ngoài tầm bắn rồi biến mất.
  static const bulletMaxDistance = 400.0;

  static const enemies = {
    EnemyType.slime: EnemyStats(
      spawnsFrom: 0,
      hp: 20,
      speed: 60,
      damage: 10,
      radius: 16,
      xp: 1,
      imageWidth: 44,
      attack: EnemyAttack(
        startsFrom: 45,
        damage: 6,
        interval: 3.5,
        range: 180,
        speed: 130,
        radius: 7,
      ),
    ),
    EnemyType.bat: EnemyStats(
      spawnsFrom: 60,
      hp: 12,
      speed: 110,
      damage: 8,
      radius: 14,
      xp: 1,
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
      spawnsFrom: 120,
      hp: 80,
      speed: 40,
      damage: 20,
      radius: 26,
      xp: 5,
      imageWidth: 72,
      attack: EnemyAttack(
        damage: 14,
        interval: 4.0,
        range: 260,
        speed: 110,
        radius: 12,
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

  /// XP cần để từ [level] lên cấp kế tiếp.
  static int xpToNext(int level) => 5 + (level - 1) * 4;

  /// XP cần để Level người chơi đi từ [level] lên kế tiếp.
  static int playerXpToNext(int level) => 400 + (level - 1) * 200;

  static const upgradeChoices = 3;
  static int maxUpgradeLevel(UpgradeType type) =>
      type == UpgradeType.extraBullet ? 2 : 5;
  static const damagePerUpgrade = 0.25;
  static const fireRatePerUpgrade = 0.15;
  static const moveSpeedPerUpgrade = 0.1;
  static const hpPerUpgrade = 20;
  static const magnetPerUpgrade = 0.3;

  /// Góc giữa hai viên đạn bắn cùng lúc (radian). Đủ hẹp để hai viên vẫn
  /// trúng một Slime ở hết tầm bắn.
  static const bulletSpread = 0.15;

  static const permanentMaxLevel = 5;
  static const permanentCostPerLevel = 50;
  static const permanentHpPerLevel = 10;
  static const permanentDamagePerLevel = 2.0;

  static const reviveHpRatio = 0.5;
  static const reviveInvulnerability = 2.0;
  static const revivePushRadius = 200.0;

  static const scorePerKill = 10;
  static const scorePerSecond = 5;
  static const scorePerCoin = 50;
}
