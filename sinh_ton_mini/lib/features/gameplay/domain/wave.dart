import 'balance.dart';
import 'entities/enemy_type.dart';

enum WaveOutcome { ongoing, cleared, won, lost }

/// Luật của đợt thứ [number], đếm từ 1.
class Wave {
  const Wave(this.number)
    : assert(number >= 1 && number <= Balance.waveCount, 'wave out of range');

  final int number;

  bool get isBoss => number == Balance.waveCount;
  int get seconds => Balance.waveSeconds[number - 1];

  /// Đợt trùm chỉ sinh thêm Slime.
  List<EnemyType> get enemyTypes => isBoss
      ? const [EnemyType.slime]
      : [
          for (final MapEntry(key: type, value: from)
              in Balance.enemyFromWave.entries)
            if (number >= from) type,
        ];

  bool canShoot(EnemyType type) => number >= Balance.enemyShootsFromWave[type]!;

  /// Khoảng cách giữa hai lần sinh, giảm đều tới đợt ngay trước trùm.
  double get spawnInterval => isBoss
      ? Balance.bossWaveSpawnInterval
      : Balance.spawnIntervalStart +
            (Balance.spawnIntervalEnd - Balance.spawnIntervalStart) *
                (number - 1) /
                (Balance.waveCount - 2);

  double enemyHp(EnemyType type) =>
      Balance.enemies[type]!.hp * _growth(Balance.enemyHpPercentPerWave);

  double enemyTouchDamage(EnemyType type) =>
      Balance.enemies[type]!.damage *
      _growth(Balance.enemyDamagePercentPerWave);

  double enemyShotDamage(EnemyType type) =>
      Balance.enemies[type]!.attack.damage *
      _growth(Balance.enemyDamagePercentPerWave);

  double _growth(int percent) => (100 + percent * (number - 1)) / 100;

  /// Kết cục của đợt khi người chơi còn sống. Hạ trùm đúng lúc hết giờ vẫn
  /// thắng.
  WaveOutcome outcome({required double elapsed, bool bossDefeated = false}) {
    if (isBoss && bossDefeated) return WaveOutcome.won;
    if (elapsed < seconds) return WaveOutcome.ongoing;
    return isBoss ? WaveOutcome.lost : WaveOutcome.cleared;
  }
}
