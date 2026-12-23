import '../balance.dart';
import 'player_stats.dart';
import 'upgrade_type.dart';

/// Ván đang ở đâu. Mỗi giá trị ứng với đúng một overlay trên màn chơi.
enum RunPhase { playing, choosingUpgrade, paused, reviving, finished }

/// Phần trạng thái ván đổi theo sự kiện. Vị trí, đạn, địch đổi theo frame nên
/// nằm trong component Flame, không nằm ở đây.
class RunState {
  const RunState._({
    required this.phase,
    required this.permanentHpLevel,
    required this.permanentDamageLevel,
    required this.stats,
    required this.hp,
    required this.level,
    required this.xp,
    required this.upgrades,
    required this.options,
    required this.kills,
    required this.secondsLeft,
    required this.reviveUsed,
    required this.rerollUsed,
    required this.coinsDoubled,
  });

  factory RunState.start({
    int permanentHpLevel = 0,
    int permanentDamageLevel = 0,
  }) {
    final stats = PlayerStats(
      permanentHpLevel: permanentHpLevel,
      permanentDamageLevel: permanentDamageLevel,
    );
    return RunState._(
      phase: RunPhase.playing,
      permanentHpLevel: permanentHpLevel,
      permanentDamageLevel: permanentDamageLevel,
      stats: stats,
      hp: stats.maxHp,
      level: 1,
      xp: 0,
      upgrades: const {},
      options: const [],
      kills: 0,
      secondsLeft: Balance.runSeconds,
      reviveUsed: false,
      rerollUsed: false,
      coinsDoubled: false,
    );
  }

  final RunPhase phase;
  final int permanentHpLevel;
  final int permanentDamageLevel;
  final PlayerStats stats;
  final int hp;
  final int level;

  /// XP đã có trong cấp hiện tại.
  final int xp;
  final Map<UpgradeType, int> upgrades;

  /// Các nâng cấp đang chờ người chơi chọn.
  final List<UpgradeType> options;
  final int kills;
  final int secondsLeft;
  final bool reviveUsed;
  final bool rerollUsed;
  final bool coinsDoubled;

  int get maxHp => stats.maxHp;

  int get xpNeeded => Balance.xpToNext(level);

  /// Tiến độ tới cấp kế tiếp, từ 0 đến 1.
  double get xpProgress => (xp / xpNeeded).clamp(0, 1);

  int get secondsSurvived => Balance.runSeconds - secondsLeft;

  int get score =>
      kills * Balance.scorePerKill + secondsSurvived * Balance.scorePerSecond;

  int get coins => score ~/ Balance.scorePerCoin * (coinsDoubled ? 2 : 1);

  /// Đã nhận thưởng từ ít nhất một quảng cáo trong ván.
  bool get usedRewardedAd => reviveUsed || rerollUsed || coinsDoubled;

  RunState copyWith({
    RunPhase? phase,
    int? hp,
    int? level,
    int? xp,
    Map<UpgradeType, int>? upgrades,
    List<UpgradeType>? options,
    int? kills,
    int? secondsLeft,
    bool? reviveUsed,
    bool? rerollUsed,
    bool? coinsDoubled,
  }) {
    return RunState._(
      phase: phase ?? this.phase,
      permanentHpLevel: permanentHpLevel,
      permanentDamageLevel: permanentDamageLevel,
      stats: upgrades == null
          ? stats
          : PlayerStats(
              permanentHpLevel: permanentHpLevel,
              permanentDamageLevel: permanentDamageLevel,
              upgrades: upgrades,
            ),
      hp: hp ?? this.hp,
      level: level ?? this.level,
      xp: xp ?? this.xp,
      upgrades: upgrades ?? this.upgrades,
      options: options ?? this.options,
      kills: kills ?? this.kills,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      reviveUsed: reviveUsed ?? this.reviveUsed,
      rerollUsed: rerollUsed ?? this.rerollUsed,
      coinsDoubled: coinsDoubled ?? this.coinsDoubled,
    );
  }

  Object get _values => (
    phase,
    permanentHpLevel,
    permanentDamageLevel,
    hp,
    level,
    xp,
    // Map và List so sánh theo tham chiếu, nên đổi ra chuỗi để so theo giá trị.
    [for (final type in UpgradeType.values) upgrades[type] ?? 0].join(','),
    options.join(','),
    kills,
    secondsLeft,
    reviveUsed,
    rerollUsed,
    coinsDoubled,
  );

  @override
  bool operator ==(Object other) =>
      other is RunState && other._values == _values;

  @override
  int get hashCode => _values.hashCode;
}
