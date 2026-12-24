import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../../core/drawing/game_art.dart';
import '../../../domain/balance.dart';
import '../../../domain/entities/weapon.dart';
import '../survival_game.dart';
import 'enemy.dart';

/// Các vũ khí đang mang, vẽ quanh người chơi. Mỗi món tự bắn địch gần nhất
/// trong tầm của nó; không có mục tiêu thì giữ sẵn phát bắn.
class WeaponRig extends Component with HasGameReference<SurvivalGame> {
  static const _iconSize = 22.0;

  /// Chỗ của từng ô vũ khí so với tâm người chơi.
  static const _offsets = [
    Offset(40, -13),
    Offset(-40, -13),
    Offset(26, -42),
    Offset(-26, -42),
    Offset(42, 16),
    Offset(-42, 16),
  ];

  final List<_MountedWeapon> _mounted = [];

  void equip(List<Weapon> weapons) {
    _mounted.clear();
    for (final (slot, weapon) in weapons.indexed) {
      _mounted.add(
        _MountedWeapon(
          weapon,
          _offsets[slot],
          cooldown: slot * Balance.weaponStagger,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (game.isWaveOver) return;
    for (final mounted in _mounted) {
      mounted.cooldown -= dt;
      if (mounted.cooldown > 0) continue;
      final target = game.nearestEnemy(
        game.player.position,
        within: game.stats.weaponRange(mounted.weapon),
      );
      if (target == null) {
        mounted.cooldown = 0;
        continue;
      }
      _fire(mounted, target);
      // Cộng dồn phần lẻ của frame để nhịp bắn không phụ thuộc số khung hình.
      mounted.cooldown += game.stats.weaponInterval(mounted.weapon);
    }
  }

  void _fire(_MountedWeapon mounted, Enemy target) {
    final from = game.player.position + mounted.offset;
    final aim = target.position - from;
    if (!aim.isZero()) mounted.angle = atan2(aim.y, aim.x);
    game.attack(mounted.weapon, from: from, target: target);
  }

  @override
  void render(Canvas canvas) {
    final center = game.player.position;
    for (final mounted in _mounted) {
      final pointsLeft = cos(mounted.angle) < 0;
      canvas
        ..save()
        ..translate(center.x + mounted.offset.x, center.y + mounted.offset.y)
        ..rotate(mounted.angle)
        // Lật theo trục dọc để báng súng không ngửa lên trời khi bắn sang trái.
        ..scale(1, pointsLeft ? -1 : 1)
        ..rotate(mounted.artAngle);
      mounted.art.paint(canvas, _iconSize);
      canvas.restore();
    }
  }
}

class _MountedWeapon {
  _MountedWeapon(this.weapon, Offset offset, {required this.cooldown})
    : offset = Vector2(offset.dx, offset.dy),
      art = GameArt.of(weapon.type);

  final Weapon weapon;
  final Vector2 offset;
  final GameArt art;
  double cooldown;

  /// Hướng ngắm của phát gần nhất.
  double angle = 0;

  /// Hình gậy và kiếm trên bản vẽ chĩa chéo lên, các hình khác chĩa sang phải.
  double get artAngle => switch (weapon.type) {
    WeaponType.lightningStaff || WeaponType.woodenSword => pi / 4,
    _ => 0,
  };
}
