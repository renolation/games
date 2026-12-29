/// Cách một chiêu chọn mục tiêu ở đội địch.
enum TargetRule {
  nearest,
  all,
  weakest,
  strongest,
  lane,
  frontColumn,
  backColumn,
  backRandom,
  random1,
  random2,
  random3,
  random4,
}

/// Ultimate của một tướng. Số phần trăm giữ nguyên như bảng gốc: 260 là 260%.
class Skill {
  const Skill({
    required this.name,
    this.text = '',
    this.target,
    this.power = 0,
    this.execute = 0,
    this.lifesteal = 0,
    this.pierce = 0,
    this.stunChance = 0,
    this.burn = 0,
    this.attackDown = 0,
    this.defenseDown = 0,
    this.rageDrain = 0,
    this.shield = 0,
    this.allies,
    this.heal = 0,
    this.rage = 0,
    this.attackUp = 0,
    this.defenseUp = 0,
    this.cleanse = false,
  });

  final String name;

  /// Lời tả cho người chơi.
  final String text;

  /// `null` khi chiêu không đánh địch.
  final TargetRule? target;
  final double power;

  /// Thêm sát thương lên mục tiêu dưới nửa máu.
  final double execute;
  final double lifesteal;
  final double pierce;
  final double stunChance;
  final double burn;
  final double attackDown;
  final double defenseDown;
  final double rageDrain;
  final double shield;

  /// Số đồng đội ít máu nhất được hỗ trợ; 0 là cả đội, `null` là không hỗ trợ.
  final int? allies;
  final double heal;
  final double rage;
  final double attackUp;
  final double defenseUp;
  final bool cleanse;
}

/// Nội tại. Các nhóm `on...` chỉ có tác dụng khi điều kiện xảy ra.
class Passive {
  const Passive({
    this.name = '',
    this.text = '',
    this.health = 0,
    this.attack = 0,
    this.defense = 0,
    this.speed = 0,
    this.critical = 0,
    this.dodge = 0,
    this.resist = 0,
    this.lifesteal = 0,
    this.pierce = 0,
    this.startRage = 0,
    this.teamAttack = 0,
    this.teamHealth = 0,
    this.teamDefense = 0,
    this.teamSpeed = 0,
    this.teamStartRage = 0,
    this.factionAttack = 0,
    this.factionHealth = 0,
    this.onStart,
    this.onTurn,
    this.onHurt,
    this.onHalfHealth,
    this.onKill,
  });

  final String name;
  final String text;
  final double health;
  final double attack;
  final double defense;
  final double speed;
  final double critical;
  final double dodge;
  final double resist;
  final double lifesteal;
  final double pierce;
  final double startRage;
  final double teamAttack;
  final double teamHealth;
  final double teamDefense;
  final double teamSpeed;
  final double teamStartRage;
  final double factionAttack;
  final double factionHealth;
  final OnStart? onStart;
  final OnTurn? onTurn;
  final OnHurt? onHurt;
  final OnHalfHealth? onHalfHealth;
  final OnKill? onKill;
}

typedef OnStart = ({
  double teamShield,
  double shield,
  double attackDown,
  double defenseDown,
});
typedef OnTurn = ({double heal, double teamHeal});
typedef OnHurt = ({double rage, double reflect});
typedef OnHalfHealth = ({
  double attack,
  double resist,
  double shield,
  double heal,
});
typedef OnKill = ({double rage, double attack, double heal});
