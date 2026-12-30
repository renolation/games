import 'dart:math';

import '../../../../core/entities/hero_traits.dart';
import '../../../../core/random/game_random.dart';
import '../entities/battle_event.dart';
import '../entities/battle_member.dart';
import '../entities/battle_report.dart';
import '../entities/battle_rules.dart';
import '../entities/skill.dart';
import 'hero_growth.dart';

/// Tính trọn một trận. Cùng hai đội và cùng hạt giống thì luôn cho cùng diễn
/// biến.
///
/// Chuyển nguyên từ `docs/goc/so-lieu/luat.js`. Thứ tự phép nhân và thứ tự gọi
/// số ngẫu nhiên phải giữ như `luat.js`, `battle_engine_test.dart` đối chiếu từng
/// con số.
class BattleEngine {
  BattleEngine._(
    List<BattleMember> allies,
    List<BattleMember> enemies,
    int seed,
    this._rules,
  ) : _random = GameRandom(seed) {
    _teams = [
      _buildTeam(allies, 0, _rules.ally),
      _buildTeam(enemies, 1, _rules.enemy),
    ];
    _units = [..._teams[0], ..._teams[1]];
    for (final (index, unit) in _units.indexed) {
      unit.index = index;
    }
    if (_rules.boss case final boss?) {
      _boss = _teams[1].first..cannotFall = boss.cannotFall;
    }
  }

  static const maxRounds = 20;
  static const maxRage = 100.0;

  static const _startRage = 50.0;
  static const _basicRage = 35.0;
  static const _hurtRage = 12.0;
  static const _criticalChance = 15.0;
  static const _criticalFactor = 1.5;
  static const _counterFactor = 1.25;

  /// Đánh thường trúng cả hàng thì mỗi mục tiêu chỉ nhận chừng này phần trăm.
  static const _basicColumnPower = 70.0;

  /// Phe này khắc phe nào.
  static const counters = {
    Faction.wei: Faction.shu,
    Faction.shu: Faction.wu,
    Faction.wu: Faction.wei,
    Faction.divine: Faction.demon,
    Faction.demon: Faction.divine,
  };

  final GameRandom _random;
  final BattleRules _rules;
  _Unit? _boss;

  /// Sát thương cộng dồn lên trùm vì trúng đòn thường.
  double _bossMark = 0;
  bool _isBossBroken = false;
  bool _areMinionsCleared = false;
  final _events = <BattleEvent>[];
  late final List<List<_Unit>> _teams;
  late final List<_Unit> _units;

  static BattleReport run({
    required List<BattleMember> allies,
    required List<BattleMember> enemies,
    required int seed,
    BattleRules rules = BattleRules.none,
  }) => BattleEngine._(allies, enemies, seed, rules)._run();

  /// Phần trăm công và máu cộng cho đội có nhiều tướng cùng phe.
  static int factionBonus(Iterable<Faction> factions) {
    final counts = <Faction, int>{};
    for (final faction in factions) {
      counts.update(faction, (count) => count + 1, ifAbsent: () => 1);
    }
    final sorted = counts.values.toList()..sort((a, b) => b - a);
    if (sorted.isEmpty) return 0;
    if (sorted.first >= 5) return 25;
    if (sorted.first == 4) return 20;
    if (sorted.first < 3) return 0;
    return sorted.length > 1 && sorted[1] == 2 ? 15 : 10;
  }

  BattleReport _run() {
    _applyOpeningDebuffs();
    final initial = [for (final unit in _units) unit.vitals];
    for (final unit in _units) {
      unit.reported = unit.vitals;
    }
    final (isWin, rounds) = _fight();
    return BattleReport(
      units: [
        for (final (index, unit) in _units.indexed)
          BattleUnit(
            member: unit.member,
            isEnemy: unit.side == 1,
            initial: initial[index],
            last: unit.vitals,
            isBoss: unit == _boss,
          ),
      ],
      events: List.unmodifiable(_events),
      isWin: isWin,
      rounds: rounds,
      maxRounds: _rules.maxRounds,
    );
  }

  (bool isWin, int rounds) _fight() {
    final order = [..._units]
      ..sort((a, b) {
        final bySpeed = b.speed.compareTo(a.speed);
        if (bySpeed != 0) return bySpeed;
        final bySide = a.side - b.side;
        return bySide != 0 ? bySide : a.slot - b.slot;
      });
    for (var round = 1; round <= _rules.maxRounds; round++) {
      _events.add(RoundStarted(round));
      _startRound(round);
      // Tốc độ chỉ đổi trước trận nên thứ tự này đúng cho mọi vòng.
      for (final unit in order) {
        if (!unit.isAlive) continue;
        final team = _teams[unit.side];
        final foes = _teams[1 - unit.side];
        _takeTurn(unit, team, foes);
        if (unit == _boss) _isBossBroken = false;
        _checkMinions();
        if (_rules.mustAllSurvive && _teams[0].any((ally) => !ally.isAlive)) {
          return (false, round);
        }
        if (!foes.any((foe) => foe.isAlive)) return (unit.side == 0, round);
        if (!team.any((ally) => ally.isAlive)) return (unit.side == 1, round);
      }
    }
    // Hết vòng thì bên thủ thắng.
    return (_rules.isWinAtLimit, _rules.maxRounds);
  }

  SideRules _rulesOf(_Unit unit) => unit.side == 0 ? _rules.ally : _rules.enemy;

  /// Các luật tính ở đầu vòng.
  void _startRound(int round) {
    if (round > 1) {
      for (final unit in _units) {
        if (!unit.isAlive) continue;
        final rules = _rulesOf(unit);
        if (rules.roundRage != 0) {
          unit.rage = (unit.rage + rules.roundRage).clamp(0, maxRage);
          _report(unit);
        }
        if (rules.roundHealing > 0) {
          _heal(unit, unit.maxHealth * rules.roundHealing / 100);
        }
      }
    }
    final boss = _boss;
    final rules = _rules.boss;
    if (boss == null || rules == null || !boss.isAlive) return;
    if (rules.shieldEvery > 0 && (round - 1) % rules.shieldEvery == 0) {
      final attack = _teams[0].fold(0.0, (sum, ally) => sum + ally.attack);
      boss.shield = attack * rules.shieldPower / 100;
      _isBossBroken = false;
      _events.add(RuleTriggered(boss.index, BattleNotice.shield));
      _report(boss);
    }
    if (round == rules.enrageRound) {
      boss.bonusAttack += rules.enrageAttack;
      _events.add(RuleTriggered(boss.index, BattleNotice.enraged));
    }
    if (rules.minionsEvery > 0 &&
        round > 1 &&
        (round - 1) % rules.minionsEvery == 0) {
      _areMinionsCleared = false;
      for (final minion in _teams[1].skip(1)) {
        if (minion.isAlive) continue;
        minion
          ..revive()
          ..isDefeatReported = false;
        _events.add(UnitRevived(minion.index));
        _report(minion);
      }
    }
  }

  void _checkMinions() {
    final boss = _boss;
    if (boss == null || _areMinionsCleared || !boss.isAlive) return;
    if ((_rules.boss?.minionsEvery ?? 0) == 0) return;
    if (_teams[1].skip(1).any((minion) => minion.isAlive)) return;
    _areMinionsCleared = true;
    boss.isStunned = true;
    _events.add(StatusApplied(boss.index, BattleStatus.stunned));
  }

  /// Hệ số sát thương và hiệu ứng kèm theo của luật riêng.
  double _ruleFactor(_Unit unit, _Unit target, {required bool isUltimate}) {
    var percent = 0.0;
    for (final rule in _rulesOf(unit).strikes) {
      if (rule.matches(unit.member, target.member, isUltimate: isUltimate)) {
        percent += rule.percent;
      }
    }
    if (target == _boss) {
      final rules = _rules.boss!;
      percent += _bossMark;
      if (_isBossBroken) percent += rules.brokenBonus;
      if (rules.intactFrontBonus != 0) {
        final front = _teams[0].where((ally) => ally.column == 0);
        if (front.isNotEmpty && front.every((ally) => ally.isAlive)) {
          percent += rules.intactFrontBonus;
        }
      }
    }
    return max(0.1, 1 + percent / 100);
  }

  void _applyStrikeRules(_Unit unit, _Unit target, {required bool isUltimate}) {
    if (target == _boss && !isUltimate) {
      final rules = _rules.boss!;
      _bossMark = min(rules.maxMark, _bossMark + rules.basicMark);
    }
    for (final rule in _rulesOf(unit).strikes) {
      if (rule.burn == 0 && rule.stunChance == 0) continue;
      if (!rule.matches(unit.member, target.member, isUltimate: isUltimate)) {
        continue;
      }
      if (rule.burn > 0) {
        final burn = unit.power * rule.burn / 100;
        target
          ..burn = target.burnTurns > 0 ? max(target.burn, burn) : burn
          ..burnTurns = 2;
        _events.add(StatusApplied(target.index, BattleStatus.burning));
      }
      if (rule.stunChance > 0 && _random.nextDouble() * 100 < rule.stunChance) {
        target.isStunned = true;
        _events.add(StatusApplied(target.index, BattleStatus.stunned));
      }
    }
  }

  void _takeTurn(_Unit unit, List<_Unit> team, List<_Unit> foes) {
    _events.add(TurnStarted(unit.index));
    if (unit.burnTurns > 0) {
      unit.burnTurns--;
      unit.absorb(unit.burn, ignoresShield: true);
      _events.add(
        DamageDealt(unit.index, unit.burn, source: DamageSource.burn),
      );
      _report(unit);
      if (!unit.isAlive) return;
    }
    for (final passive in unit.passives) {
      final effect = passive.onTurn;
      if (effect == null) continue;
      if (effect.heal > 0) _heal(unit, unit.maxHealth * effect.heal / 100);
      if (effect.teamHeal > 0) {
        for (final ally in team) {
          if (ally.isAlive) _heal(ally, unit.power * effect.teamHeal / 100);
        }
      }
    }
    if (unit.isStunned) {
      unit.isStunned = false;
      _events.add(TurnSkipped(unit.index));
    } else if (unit.rage >= maxRage) {
      _useUltimate(unit, team, foes);
    } else {
      _attack(unit, foes);
    }
    unit.expireEffects();
  }

  void _attack(_Unit unit, List<_Unit> foes) {
    final boss = unit == _boss ? _rules.boss : null;
    final rule = boss?.basicTarget ?? unit.member.hero.basicTarget;
    final targets = _select(unit, foes, rule);
    _startAction(unit, targets, isUltimate: false);
    final power =
        boss?.basicPower ??
        (rule == TargetRule.frontColumn ? _basicColumnPower : 100.0);
    for (final target in targets) {
      _strike(unit, target, power);
    }
    unit.addRage(_basicRage);
    _report(unit);
  }

  void _useUltimate(_Unit unit, List<_Unit> team, List<_Unit> foes) {
    final skill = unit.member.hero.ultimate;
    unit.rage = 0;
    final rule =
        (unit == _boss ? _rules.boss?.ultimateTarget : null) ?? skill.target;
    final targets = rule == null ? <_Unit>[] : _select(unit, foes, rule);
    _startAction(unit, targets, isUltimate: true);
    _report(unit);

    for (final target in targets) {
      _strike(unit, target, skill.power, skill);
      if (target.isAlive) _applyDebuffs(unit, target, skill);
      _report(target);
    }
    if (rule != null && skill.shield > 0 && skill.allies == null) {
      unit.shield += unit.maxHealth * skill.shield / 100;
      _report(unit);
    }
    if (skill.allies case final count?) {
      _supportAllies(unit, _pickAllies(team, count), skill);
    }
  }

  void _startAction(
    _Unit unit,
    List<_Unit> targets, {
    required bool isUltimate,
  }) => _events.add(
    ActionStarted(
      unit.index,
      isUltimate: isUltimate,
      targets: [for (final target in targets) target.index],
    ),
  );

  void _applyDebuffs(_Unit unit, _Unit target, Skill skill) {
    if (skill.stunChance > 0 && _random.nextDouble() * 100 < skill.stunChance) {
      target.isStunned = true;
      _events.add(StatusApplied(target.index, BattleStatus.stunned));
    }
    if (skill.burn > 0) {
      target
        ..burn = unit.power * skill.burn / 100
        ..burnTurns = 2;
      _events.add(StatusApplied(target.index, BattleStatus.burning));
    }
    if (skill.attackDown > 0) {
      target.attackDown.set(skill.attackDown);
      _events.add(StatusApplied(target.index, BattleStatus.attackDown));
    }
    if (skill.defenseDown > 0) {
      target.defenseDown.set(skill.defenseDown);
      _events.add(StatusApplied(target.index, BattleStatus.defenseDown));
    }
    if (skill.rageDrain > 0) {
      target.rage = max(0, target.rage - skill.rageDrain);
    }
  }

  void _supportAllies(_Unit unit, List<_Unit> allies, Skill skill) {
    for (final ally in allies) {
      if (skill.heal > 0) _heal(ally, unit.power * skill.heal / 100);
      if (skill.rage > 0 && ally != unit) ally.addRage(skill.rage);
      if (skill.attackUp > 0) {
        ally.attackUp.set(skill.attackUp);
        _events.add(StatusApplied(ally.index, BattleStatus.attackUp));
      }
      if (skill.defenseUp > 0) {
        ally.defenseUp.set(skill.defenseUp);
        _events.add(StatusApplied(ally.index, BattleStatus.defenseUp));
      }
      if (skill.shield > 0) {
        ally.shield += ally.maxHealth * skill.shield / 100;
      }
      if (skill.cleanse) ally.cleanse();
      _report(ally);
    }
  }

  List<_Unit> _pickAllies(List<_Unit> team, int count) {
    final alive = [
      for (final ally in team)
        if (ally.isAlive) ally,
    ];
    if (count == 0) return alive;
    _sortBy(
      alive,
      (ally) => ally.health / ally.maxHealth,
      (ally) => ally.index,
    );
    return alive.take(count).toList();
  }

  void _strike(_Unit unit, _Unit target, double power, [Skill? skill]) {
    if (!target.isAlive || !unit.isAlive) return;
    if (_random.nextDouble() * 100 < target.dodge) {
      _events.add(AttackDodged(target.index));
      return;
    }

    final pierce = unit.pierce + (skill?.pierce ?? 0);
    final defense = max(
      0.0,
      target.defense *
          (1 + (target.defenseUp.value - target.defenseDown.value) / 100) *
          (1 - pierce / 100),
    );
    final scale = HeroGrowth.defenseScale(unit.member.level);
    final isCounter = counters[unit.faction] == target.faction;
    final isCritical = _random.nextDouble() * 100 < unit.critical;
    var damage =
        unit.power *
        power /
        100 *
        scale /
        (scale + defense) *
        (isCounter ? _counterFactor : 1) *
        (1 - target.resist / 100) *
        (isCritical ? _criticalFactor : 1) *
        (0.9 + _random.nextDouble() * 0.2);
    if (skill != null &&
        skill.execute > 0 &&
        target.health < target.maxHealth / 2) {
      damage *= 1 + skill.execute / 100;
    }

    damage *= _ruleFactor(unit, target, isUltimate: skill != null);

    final hadShield = target.shield > 0;
    target.absorb(damage);
    _events.add(DamageDealt(target.index, damage, isCritical: isCritical));
    if (target == _boss && hadShield && target.shield <= 0) {
      if (_rules.boss!.brokenBonus > 0) {
        _isBossBroken = true;
        _events.add(RuleTriggered(target.index, BattleNotice.broken));
      }
    }
    if (target.isAlive) {
      _applyStrikeRules(unit, target, isUltimate: skill != null);
    }
    final lifesteal = unit.lifesteal + (skill?.lifesteal ?? 0);
    if (lifesteal > 0) _heal(unit, damage * lifesteal / 100);

    if (target.isAlive) {
      _onHurt(unit, target, damage);
      _report(target);
    } else {
      _report(target);
      _onKill(unit);
    }
    _report(unit);
  }

  void _onHurt(_Unit attacker, _Unit unit, double damage) {
    unit.addRage(_hurtRage);
    for (final passive in unit.passives) {
      if (passive.onHurt case final effect?) {
        if (effect.rage > 0) unit.addRage(effect.rage);
        if (effect.reflect > 0) {
          final reflected =
              min(damage, unit.maxHealth * 0.2) * effect.reflect / 100;
          attacker.absorb(reflected);
          _events.add(
            DamageDealt(
              attacker.index,
              reflected,
              source: DamageSource.reflect,
            ),
          );
        }
      }
      final effect = passive.onHalfHealth;
      if (effect != null &&
          !unit.hasUsedHalfHealth &&
          unit.health < unit.maxHealth / 2) {
        // Cờ chung cho mọi nội tại loại này, như `luat.js`.
        unit.hasUsedHalfHealth = true;
        unit.bonusAttack += effect.attack;
        unit.resist += effect.resist;
        if (effect.shield > 0) {
          unit.shield += unit.maxHealth * effect.shield / 100;
        }
        if (effect.heal > 0) _heal(unit, unit.maxHealth * effect.heal / 100);
      }
    }
  }

  void _onKill(_Unit unit) {
    for (final passive in unit.passives) {
      final effect = passive.onKill;
      if (effect == null) continue;
      unit.addRage(effect.rage);
      unit.bonusAttack += effect.attack;
      if (effect.heal > 0) _heal(unit, unit.maxHealth * effect.heal / 100);
    }
  }

  void _heal(_Unit unit, double amount) {
    final before = unit.health;
    var percent = _rulesOf(unit).healing;
    if (unit == _boss && unit.burnTurns > 0) {
      percent += _rules.boss!.burnedHealing;
    }
    final healed = percent == 0 ? amount : amount * max(0, 1 + percent / 100);
    unit.health = min(unit.maxHealth, unit.health + healed);
    if (unit.health > before) {
      _events.add(Healed(unit.index, unit.health - before));
    }
    _report(unit);
  }

  /// Báo máu, khiên, nộ nếu có đổi, và báo gục đúng một lần.
  void _report(_Unit unit) {
    final vitals = unit.vitals;
    if (vitals == unit.reported) return;
    unit.reported = vitals;
    _events.add(VitalsChanged(unit.index, vitals));
    if (!unit.isAlive && !unit.isDefeatReported) {
      unit.isDefeatReported = true;
      _events.add(UnitDefeated(unit.index));
    }
  }

  List<_Unit> _select(_Unit unit, List<_Unit> foes, TargetRule rule) {
    final alive = [
      for (final foe in foes)
        if (foe.isAlive) foe,
    ];
    if (alive.isEmpty) return const [];

    _Unit nearest() =>
        ([...alive]..sort((a, b) {
              final byLane =
                  (a.lane - unit.lane).abs() - (b.lane - unit.lane).abs();
              if (byLane != 0) return byLane;
              final byColumn = a.column - b.column;
              return byColumn != 0 ? byColumn : a.slot - b.slot;
            }))
            .first;

    List<_Unit> random(int count) {
      for (var i = alive.length - 1; i > 0; i--) {
        final j = (_random.nextDouble() * (i + 1)).floor();
        final picked = alive[j];
        alive[j] = alive[i];
        alive[i] = picked;
      }
      return alive.take(count).toList();
    }

    List<_Unit> column(int Function(int, int) pick) {
      final edge = alive.map((foe) => foe.column).reduce(pick);
      return [
        for (final foe in alive)
          if (foe.column == edge) foe,
      ];
    }

    switch (rule) {
      case TargetRule.nearest:
        return [nearest()];
      case TargetRule.all:
        return alive;
      case TargetRule.weakest:
        _sortBy(alive, (foe) => foe.health / foe.maxHealth, (foe) => foe.slot);
        return [alive.first];
      case TargetRule.strongest:
        _sortBy(alive, (foe) => -foe.attack, (foe) => foe.slot);
        return [alive.first];
      case TargetRule.lane:
        final lane = nearest().lane;
        return [
          for (final foe in alive)
            if (foe.lane == lane) foe,
        ];
      case TargetRule.frontColumn:
        return column(min);
      case TargetRule.backColumn:
        return column(max);
      case TargetRule.backRandom:
        final back = column(max);
        return [back[(_random.nextDouble() * back.length).floor()]];
      case TargetRule.random1:
        return random(1);
      case TargetRule.random2:
        return random(2);
      case TargetRule.random3:
        return random(3);
      case TargetRule.random4:
        return random(4);
    }
  }

  static void _sortBy(
    List<_Unit> units,
    double Function(_Unit) key,
    int Function(_Unit) tieBreak,
  ) => units.sort((a, b) {
    final order = key(a).compareTo(key(b));
    return order != 0 ? order : tieBreak(a) - tieBreak(b);
  });

  void _applyOpeningDebuffs() {
    for (final (side, team) in _teams.indexed) {
      for (final unit in team) {
        for (final passive in unit.passives) {
          final effect = passive.onStart;
          if (effect == null) continue;
          for (final foe in _teams[1 - side]) {
            if (effect.attackDown > 0) {
              foe.attackDown.set(max(foe.attackDown.value, effect.attackDown));
            }
            if (effect.defenseDown > 0) {
              foe.defenseDown.set(
                max(foe.defenseDown.value, effect.defenseDown),
              );
            }
          }
        }
      }
    }
  }

  static List<_Unit> _buildTeam(
    List<BattleMember> members,
    int side,
    SideRules rules,
  ) {
    final bonus =
        1 + factionBonus(members.map((member) => member.hero.faction)) / 100;
    final team = [
      for (final member in members) _Unit(member, side, bonus, rules),
    ];

    void each(void Function(_Unit unit, Passive passive) apply) {
      for (final unit in team) {
        for (final passive in unit.passives) {
          apply(unit, passive);
        }
      }
    }

    void all(double Function(Passive) of, void Function(_Unit, double) apply) =>
        each((_, passive) {
          final value = of(passive);
          if (value == 0) return;
          for (final unit in team) {
            apply(unit, value);
          }
        });

    // Từng loại một, theo thứ tự của `luat.js`, để sai số dấu phẩy động khớp.
    each((unit, passive) => unit.maxHealth *= 1 + passive.health / 100);
    each((unit, passive) => unit.attack *= 1 + passive.attack / 100);
    each((unit, passive) => unit.defense *= 1 + passive.defense / 100);
    each(
      (unit, passive) => unit
        ..speed += passive.speed
        ..critical += passive.critical
        ..dodge += passive.dodge
        ..resist += passive.resist
        ..lifesteal += passive.lifesteal
        ..pierce += passive.pierce
        ..rage += passive.startRage,
    );
    all((p) => p.teamAttack, (unit, v) => unit.attack *= 1 + v / 100);
    all((p) => p.teamHealth, (unit, v) => unit.maxHealth *= 1 + v / 100);
    all((p) => p.teamDefense, (unit, v) => unit.defense *= 1 + v / 100);
    all((p) => p.teamSpeed, (unit, v) => unit.speed += v);
    all((p) => p.teamStartRage, (unit, v) => unit.rage += v);
    each((source, passive) {
      if (passive.factionAttack == 0) return;
      for (final unit in team) {
        if (unit.faction == source.faction) {
          unit.attack *= 1 + passive.factionAttack / 100;
        }
      }
    });
    each((source, passive) {
      if (passive.factionHealth == 0) return;
      for (final unit in team) {
        if (unit.faction == source.faction) {
          unit.maxHealth *= 1 + passive.factionHealth / 100;
        }
      }
    });

    for (final unit in team) {
      unit.health =
          unit.maxHealth * (rules.healthRatios[unit.slot] ?? 1).clamp(0, 1);
      if (rules.startRage != 0) unit.addRage(rules.startRage);
      if (unit.slot == rules.openerSlot) unit.rage = maxRage;
    }
    each((source, passive) {
      final effect = passive.onStart;
      if (effect == null) return;
      if (effect.teamShield > 0) {
        for (final unit in team) {
          unit.shield += unit.maxHealth * effect.teamShield / 100;
        }
      }
      if (effect.shield > 0) {
        source.shield += source.maxHealth * effect.shield / 100;
      }
    });
    return team;
  }
}

/// Mức tăng hoặc giảm có hạn, hết sau hai lượt của tướng mang nó.
class _TimedEffect {
  double value = 0;
  int _turns = 0;

  void set(double newValue) {
    value = newValue;
    _turns = 2;
  }

  void clear() => value = 0;

  void tick() {
    if (_turns > 0 && --_turns == 0) value = 0;
  }
}

class _Unit {
  factory _Unit(
    BattleMember member,
    int side,
    double factionBonus,
    SideRules rules,
  ) {
    final stats = HeroGrowth.statsOf(member);
    final breakthrough =
        member.breakthrough ?? HeroGrowth.breakthroughFor(member.level);
    final passives = member.hero.passives;
    return _Unit._(
      member,
      side,
      maxHealth: stats.health * factionBonus * member.scale * member.vigor,
      attack: stats.attack * factionBonus * member.scale,
      defense: stats.defense.toDouble(),
      speed: stats.speed.toDouble(),
      passives: [
        if (passives.isNotEmpty && breakthrough >= 1) passives[0],
        if (passives.length > 1 && breakthrough >= 3) passives[1],
        ...member.extraPassives,
        for (final (who, passive) in rules.passives)
          if (who.matches(member)) passive,
      ],
    );
  }

  _Unit._(
    this.member,
    this.side, {
    required this.maxHealth,
    required this.attack,
    required this.defense,
    required this.speed,
    required this.passives,
  });

  final BattleMember member;
  final int side;
  final List<Passive> passives;
  late final int index;

  double maxHealth;
  double attack;
  double defense;
  double speed;
  double health = 0;
  double shield = 0;
  double rage = BattleEngine._startRage;
  double critical = BattleEngine._criticalChance;
  double dodge = 0;
  double resist = 0;
  double lifesteal = 0;
  double pierce = 0;

  /// Phần công cộng thêm vĩnh viễn trong trận.
  double bonusAttack = 0;

  double burn = 0;
  int burnTurns = 0;
  bool isStunned = false;
  bool hasUsedHalfHealth = false;
  bool cannotFall = false;
  final attackUp = _TimedEffect();
  final attackDown = _TimedEffect();
  final defenseUp = _TimedEffect();
  final defenseDown = _TimedEffect();

  Vitals? reported;
  bool isDefeatReported = false;

  int get slot => member.slot;
  int get column => (slot - 1) ~/ 3;
  int get lane => (slot - 1) % 3;
  Faction get faction => member.hero.faction;
  bool get isAlive => health > 0;

  /// Công đang có, đã tính mọi mức tăng giảm.
  double get power =>
      attack * (1 + (attackUp.value + bonusAttack - attackDown.value) / 100);

  Vitals get vitals =>
      Vitals(health: health, maxHealth: maxHealth, shield: shield, rage: rage);

  void addRage(double amount) =>
      rage = (rage + amount).clamp(0, BattleEngine.maxRage);

  void absorb(double damage, {bool ignoresShield = false}) {
    final blocked = ignoresShield ? 0.0 : min(shield, damage);
    shield -= blocked;
    health -= damage - blocked;
    if (cannotFall && health < 1) health = 1;
  }

  void revive() {
    health = maxHealth;
    shield = 0;
    rage = BattleEngine._startRage;
    cleanse();
  }

  void cleanse() {
    burnTurns = 0;
    isStunned = false;
    attackDown.clear();
    defenseDown.clear();
  }

  void expireEffects() {
    attackUp.tick();
    defenseUp.tick();
    attackDown.tick();
    defenseDown.tick();
  }
}
