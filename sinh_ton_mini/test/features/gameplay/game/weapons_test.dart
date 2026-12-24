import 'package:flame/extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/combat_stats.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/enemy_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/stat_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/weapon.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/wave.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/enemy.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/weapon_rig.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/survival_game.dart';

import '../../../support/fakes.dart';
import 'pump_survival_game.dart';

void main() {
  setUpAll(preloadGameImages);

  Enemy place(SurvivalGame game, Offset fromPlayer) {
    final enemy = Enemy()
      ..spawn(
        EnemyType.giant,
        game.player.position.toOffset() + fromPlayer,
        wave: const Wave(1),
        firstAttackDelay: double.infinity,
      )
      ..hp = 9999;
    game.enemies.add(enemy);
    game.world.add(enemy);
    return enemy;
  }

  void equip(SurvivalGame game, List<WeaponType> types) => game.world.children
      .query<WeaponRig>()
      .single
      .equip([for (final type in types) Weapon(type)]);

  double lost(Enemy enemy) => 9999 - enemy.hp;

  /// Để một vũ khí bắn đúng một phát.
  Future<void> fireOnce(
    WidgetTester tester,
    SurvivalGame game,
    WeaponType type,
  ) async {
    equip(game, [type]);
    await runGame(tester, game, frame);
    equip(game, []);
    await runGame(tester, game, 0.8);
  }

  testWidgets('the shotgun fans out and all pellets hit up close', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final giant = place(game, const Offset(70, 0));
    final spec = Balance.weapons[WeaponType.shotgun]!;
    equip(game, [WeaponType.shotgun]);
    await runGame(tester, game, frame);
    expect(game.bullets, hasLength(spec.pellets));
    equip(game, []);
    await runGame(tester, game, 0.8);
    expect(lost(giant), spec.pellets * spec.damage);
  });

  testWidgets('a crossbow bolt passes through two enemies and stops in the '
      'third', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final row = [
      for (var i = 0; i < 4; i++) place(game, Offset(100 + i * 50, 0)),
    ];
    await fireOnce(tester, game, WeaponType.crossbow);
    final damage = Balance.weapons[WeaponType.crossbow]!.damage;
    expect(row.map(lost), [damage, damage, damage, 0]);
  });

  testWidgets('lightning jumps to the two nearest enemies in reach', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final row = [
      for (final x in [100.0, 180.0, 260.0, 340.0]) place(game, Offset(x, 0)),
    ];
    await fireOnce(tester, game, WeaponType.lightningStaff);
    final damage = Balance.weapons[WeaponType.lightningStaff]!.damage;
    expect(row.map(lost), [damage, damage, damage, 0]);
  });

  testWidgets('lightning does not jump across a wide gap', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    place(game, const Offset(60, 0));
    final far = place(game, const Offset(60 + Balance.chainRadius + 20, 0));
    await fireOnce(tester, game, WeaponType.lightningStaff);
    expect(lost(far), 0);
  });

  testWidgets('the sword hits everyone in front and pushes them back', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final front = place(game, const Offset(50, 0));
    final side = place(game, const Offset(50, 35));
    final behind = place(game, const Offset(-60, 0));
    equip(game, [WeaponType.woodenSword]);
    await runGame(tester, game, frame);
    equip(game, []);
    final before = front.position.distanceTo(game.player.position);
    await runGame(tester, game, 0.12);
    final damage = Balance.weapons[WeaponType.woodenSword]!.damage;
    expect([front, side, behind].map(lost), [damage, damage, 0]);
    expect(
      front.position.distanceTo(game.player.position) - before,
      greaterThan(30),
    );
  });

  testWidgets('each weapon waits for a target in its own range', (
    tester,
  ) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final sword = Balance.weapons[WeaponType.woodenSword]!.range;
    final giant = place(game, Offset(sword + 40, 0))..position.x += 0;
    equip(game, [WeaponType.woodenSword, WeaponType.pistol]);
    await runGame(tester, game, 0.5);
    expect(lost(giant), Balance.weapons[WeaponType.pistol]!.damage);
  });

  testWidgets('all six weapons fire on their own clocks', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final giant = place(game, const Offset(60, 0));
    equip(game, List.filled(6, WeaponType.pistol));
    await runGame(tester, game, frame);
    expect(game.bullets, hasLength(1));
    await runGame(tester, game, 1);
    // Sáu phát lệch nhau trong một giây, rồi món đầu bắn phát thứ hai.
    await runGame(tester, game, 0.3);
    expect(lost(giant), greaterThanOrEqualTo(6 * 12));
  });

  testWidgets('no more than 120 bullets fly', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    final giant = place(game, const Offset(130, 0));
    for (var i = 0; i < 40; i++) {
      game.attack(
        const Weapon(WeaponType.shotgun),
        from: game.player.position,
        target: giant,
      );
    }
    expect(game.bullets, hasLength(Balance.maxPlayerBullets));
  });

  testWidgets('crits double the damage and lifesteal heals per hit', (
    tester,
  ) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    final giant = place(game, const Offset(200, 0));
    game.damagePlayer(30);
    game.stats = CombatStats(totals: const {StatType.crit: 100});
    // Giới hạn chí mạng là 60% nên gọi nhiều lần và đếm.
    for (var i = 0; i < 400; i++) {
      giant.hp = 9999;
      game.hitEnemy(giant, 10);
      expect(lost(giant), anyOf(10, 20));
    }
    expect(state().hp, 80);
    game.stats = CombatStats(totals: const {StatType.lifesteal: 100});
    for (var i = 0; i < 400; i++) {
      game.hitEnemy(giant, 1);
    }
    expect(state().hp, 110);
  });

  testWidgets('regeneration heals every five seconds', (tester) async {
    final (:game, :state) = await pumpSurvivalGame(tester);
    game.stats = CombatStats(totals: const {StatType.regen: 3});
    game.damagePlayer(50);
    final hurt = state().hp;
    game.player.makeInvulnerable(20);
    await runGame(tester, game, 4.9);
    expect(state().hp, hurt);
    await runGame(tester, game, 0.2);
    expect(state().hp, hurt + 3);
  });
}
