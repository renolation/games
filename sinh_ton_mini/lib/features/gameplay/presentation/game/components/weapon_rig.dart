import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../../core/drawing/game_art.dart';
import '../../../domain/balance.dart';
import '../../../domain/rig/anim_spec.dart';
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

  static final _flashPaint = Paint();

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
    for (final mounted in _mounted) {
      mounted.cooldown -= dt;
      mounted.sinceFire += dt;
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
    mounted.sinceFire = 0;
    game.attack(mounted.weapon, from: from, target: target);
  }

  @override
  void render(Canvas canvas) {
    final center = game.player.position;
    for (final mounted in _mounted) {
      final pointsLeft = cos(mounted.angle) < 0;
      final dx = cos(mounted.angle);
      final dy = sin(mounted.angle);
      // Giật lùi và hất nòng theo hướng bắn, tắt dần sau khi khai hỏa.
      final kick = (1 - mounted.sinceFire / AnimSpec.recoilTime).clamp(
        0.0,
        1.0,
      );
      final recoil = kick * AnimSpec.weaponRecoil;
      final recoilTilt = kick * AnimSpec.weaponRecoilRotDeg * pi / 180;
      canvas
        ..save()
        ..translate(
          center.x + mounted.offset.x - dx * recoil,
          center.y + mounted.offset.y - dy * recoil,
        )
        ..rotate(mounted.angle)
        // Lật theo trục dọc để báng súng không ngửa lên trời khi bắn sang trái.
        ..scale(1, pointsLeft ? -1 : 1)
        ..rotate(mounted.artAngle + recoilTilt);
      mounted.art.paint(canvas, _iconSize);
      canvas.restore();

      // Chớp nòng cho súng và đồ ném, ngay sau phát bắn.
      if (mounted.hasMuzzle && mounted.sinceFire < AnimSpec.muzzleFlashTime) {
        final f = 1 - mounted.sinceFire / AnimSpec.muzzleFlashTime;
        _flashPaint.color = const Color(0xFFFFE08A).withValues(alpha: f);
        canvas.drawCircle(
          Offset(
            center.x + mounted.offset.x + dx * _iconSize * 0.9,
            center.y + mounted.offset.y + dy * _iconSize * 0.9,
          ),
          2 + 5 * f,
          _flashPaint,
        );
      }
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

  /// Giây kể từ phát bắn gần nhất, cho giật lùi và chớp nòng. Bắt đầu lớn để
  /// không chớp lúc vừa trang bị.
  double sinceFire = 999;

  /// Hướng ngắm của phát gần nhất.
  double angle = 0;

  /// Chỉ súng và đồ ném có chớp nòng; phép và chém đã có hiệu ứng riêng.
  bool get hasMuzzle =>
      weapon.spec.group == WeaponGroup.gun ||
      weapon.spec.group == WeaponGroup.thrown;

  /// Hình gậy và kiếm trên bản vẽ chĩa chéo lên, các hình khác chĩa sang phải.
  double get artAngle => switch (weapon.type) {
    WeaponType.lightningStaff || WeaponType.woodenSword => pi / 4,
    _ => 0,
  };
}
