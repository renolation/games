import '../../../../core/entities/hero_traits.dart';
import 'battle_member.dart';
import 'skill.dart';

/// Luật riêng của một trận, thêm vào luật chung. Trận thường không có luật nào
/// thì diễn biến giữ nguyên từng con số.
class BattleRules {
  const BattleRules({
    this.maxRounds = 20,
    this.isWinAtLimit = false,
    this.mustAllSurvive = false,
    this.ally = SideRules.none,
    this.enemy = SideRules.none,
    this.boss,
  });

  static const none = BattleRules();

  final int maxRounds;

  /// Hết vòng thì đội ta thắng, dùng cho trận tính điểm.
  final bool isWinAtLimit;

  /// Đội ta có người gục là thua.
  final bool mustAllSurvive;
  final SideRules ally;
  final SideRules enemy;

  /// Luật của tướng đầu tiên bên địch.
  final BossRules? boss;

  /// Thêm luật cho đội ta, như người mở màn hay máu còn lại.
  BattleRules withAlly(SideRules extra) => BattleRules(
    maxRounds: maxRounds,
    isWinAtLimit: isWinAtLimit,
    mustAllSurvive: mustAllSurvive,
    ally: ally + extra,
    enemy: enemy,
    boss: boss,
  );
}

/// Tướng nào chịu một luật; để trống hết là ai cũng chịu.
class UnitFilter {
  const UnitFilter({
    this.roles = const {},
    this.factions = const {},
    this.column,
  });

  static const everyone = UnitFilter();

  final Set<HeroRole> roles;
  final Set<Faction> factions;

  /// 0 là hàng trước, 1 là giữa, 2 là sau.
  final int? column;

  bool matches(BattleMember member) =>
      (roles.isEmpty || roles.contains(member.hero.role)) &&
      (factions.isEmpty || factions.contains(member.hero.faction)) &&
      (column == null || (member.slot - 1) ~/ 3 == column);
}

enum StrikeKind { any, basic, ultimate }

/// Đòn của bên này lên bên kia mạnh hay yếu đi, hoặc kèm hiệu ứng.
class StrikeRule {
  const StrikeRule({
    this.attacker = UnitFilter.everyone,
    this.target = UnitFilter.everyone,
    this.kind = StrikeKind.any,
    this.percent = 0,
    this.burn = 0,
    this.stunChance = 0,
  });

  final UnitFilter attacker;
  final UnitFilter target;
  final StrikeKind kind;

  /// Cộng thêm phần trăm sát thương; âm là giảm.
  final double percent;

  /// Đốt chừng này phần trăm công trong hai lượt.
  final double burn;
  final double stunChance;

  bool matches(
    BattleMember from,
    BattleMember to, {
    required bool isUltimate,
  }) =>
      (kind == StrikeKind.any || (kind == StrikeKind.ultimate) == isUltimate) &&
      attacker.matches(from) &&
      target.matches(to);
}

class SideRules {
  const SideRules({
    this.healing = 0,
    this.startRage = 0,
    this.roundRage = 0,
    this.roundHealing = 0,
    this.strikes = const [],
    this.passives = const [],
    this.healthRatios = const {},
    this.openerSlot,
  });

  static const none = SideRules();

  /// Cộng thêm phần trăm mọi lượng hồi máu; âm là giảm.
  final double healing;

  /// Cộng vào nộ lúc vào trận; âm là trừ.
  final double startRage;

  /// Cộng vào nộ ở đầu mỗi vòng, từ vòng 2; âm là trừ.
  final double roundRage;

  /// Hồi chừng này phần trăm máu ở đầu mỗi vòng, từ vòng 2.
  final double roundHealing;
  final List<StrikeRule> strikes;
  final List<(UnitFilter, Passive)> passives;

  /// Phần máu còn lại lúc vào trận, theo ô đứng; không có thì đầy máu.
  final Map<int, double> healthRatios;

  /// Người mở màn vào trận với đủ nộ.
  final int? openerSlot;

  /// Gộp hai bộ luật cho cùng một bên.
  SideRules operator +(SideRules other) => SideRules(
    healing: healing + other.healing,
    startRage: startRage + other.startRage,
    roundRage: roundRage + other.roundRage,
    roundHealing: roundHealing + other.roundHealing,
    strikes: [...strikes, ...other.strikes],
    passives: [...passives, ...other.passives],
    healthRatios: {...healthRatios, ...other.healthRatios},
    openerSlot: other.openerSlot ?? openerSlot,
  );
}

/// Cách đánh riêng của một con trùm.
class BossRules {
  const BossRules({
    this.cannotFall = false,
    this.basicTarget,
    this.ultimateTarget,
    this.basicPower = 100,
    this.shieldEvery = 0,
    this.shieldPower = 0,
    this.brokenBonus = 0,
    this.enrageRound = 0,
    this.enrageAttack = 0,
    this.burnedHealing = 0,
    this.intactFrontBonus = 0,
    this.basicMark = 0,
    this.maxMark = 0,
    this.minionsEvery = 0,
  });

  final bool cannotFall;

  /// Thay cách chọn mục tiêu của đòn thường.
  final TargetRule? basicTarget;

  /// Thay cách chọn mục tiêu của ultimate.
  final TargetRule? ultimateTarget;
  final double basicPower;

  /// Dựng khiên ở vòng 1 rồi cứ sau chừng này vòng; khiên bằng [shieldPower]
  /// phần trăm tổng công của đội ta.
  final int shieldEvery;
  final double shieldPower;

  /// Bị phá khiên thì nhận thêm chừng này phần trăm sát thương tới hết lượt kế
  /// của trùm.
  final double brokenBonus;
  final int enrageRound;
  final double enrageAttack;

  /// Cộng vào lượng hồi máu của trùm khi đang bị thiêu; âm là giảm.
  final double burnedHealing;

  /// Nhận thêm sát thương khi hàng trước của ta chưa mất ai.
  final double intactFrontBonus;

  /// Mỗi đòn thường trúng trùm cộng dồn thêm sát thương, tối đa [maxMark].
  final double basicMark;
  final double maxMark;

  /// Các tướng địch còn lại là lính, đứng dậy sau chừng này vòng. Dọn hết lính
  /// thì trùm choáng.
  final int minionsEvery;
}
