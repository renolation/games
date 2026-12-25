import 'balance.dart';
import 'entities/adventure_map.dart';
import 'entities/enemy_type.dart';

enum WaveOutcome { ongoing, cleared, won, lost }

/// Luật của đợt thứ [number], đếm từ 1. [map] là bản đồ Phiêu lưu đang chơi;
/// null nghĩa là bản đồ 1 (hệ số 1,0).
class Wave {
  const Wave(this.number, {this.map})
    : assert(number >= 1 && number <= Balance.waveCount, 'wave out of range');

  final int number;
  final AdventureMap? map;

  bool get isBoss => number == Balance.waveCount;
  int get seconds => Balance.waveSeconds[number - 1];

  /// Máu trùm của bản đồ; bản đồ 1 giữ số gốc.
  int get bossHp => (map?.bossHp ?? Balance.boss.hp).round();

  double get _hpFactor => map?.hpFactor ?? 1.0;
  double get _damageFactor => map?.damageFactor ?? 1.0;

  /// Đợt trùm chỉ sinh thêm quái chung đầu tiên.
  List<EnemyType> get enemyTypes => isBoss
      ? const [EnemyType.slime]
      : [
          for (final MapEntry(key: type, value: from)
              in Balance.enemyFromWave.entries)
            if (number >= from) type,
          // Quái riêng của bản đồ góp mặt từ màn 3.
          if (map?.specialEnemy case final special?
              when number >= Balance.specialEnemyFromWave)
            special,
        ];

  bool canShoot(EnemyType type) =>
      number >= (Balance.enemyShootsFromWave[type] ?? waveCountGuard);

  /// Lớn hơn mọi số đợt: quái không có trong bảng bắn thì không bao giờ bắn.
  static const waveCountGuard = 1 << 30;

  /// Khoảng cách giữa hai lần sinh, giảm đều tới đợt ngay trước trùm.
  double get spawnInterval => isBoss
      ? Balance.bossWaveSpawnInterval
      : Balance.spawnIntervalStart +
            (Balance.spawnIntervalEnd - Balance.spawnIntervalStart) *
                (number - 1) /
                (Balance.waveCount - 2);

  double enemyHp(EnemyType type) =>
      Balance.enemies[type]!.hp *
      _growth(Balance.enemyHpPercentPerWave) *
      _hpFactor;

  double enemyTouchDamage(EnemyType type) =>
      Balance.enemies[type]!.damage *
      _growth(Balance.enemyDamagePercentPerWave) *
      _damageFactor;

  double enemyShotDamage(EnemyType type) =>
      Balance.enemies[type]!.attack.damage *
      _growth(Balance.enemyDamagePercentPerWave) *
      _damageFactor;

  double _growth(int percent) => (100 + percent * (number - 1)) / 100;

  /// Kết cục của đợt khi người chơi còn sống. Hạ trùm đúng lúc hết giờ vẫn
  /// thắng.
  WaveOutcome outcome({required double elapsed, bool bossDefeated = false}) {
    if (isBoss && bossDefeated) return WaveOutcome.won;
    if (elapsed < seconds) return WaveOutcome.ongoing;
    return isBoss ? WaveOutcome.lost : WaveOutcome.cleared;
  }
}
