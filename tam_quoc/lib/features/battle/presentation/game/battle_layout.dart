import 'dart:ui';

/// Chỗ đứng trong khung thiết kế 390 x 844. Hai đội dàn hàng ngang đối mặt
/// nhau: hàng trước của ta nằm bên phải, gần địch nhất.
abstract final class BattleLayout {
  static const size = Size(390, 844);
  static const center = Offset(195, 422);

  /// Tâm nhìn của khung hình, dùng khi zoom.
  static const focus = Offset(195, 506);

  static const _lanes = [430.0, 522.0, 614.0];
  static const _allyColumns = [158.0, 98.0, 38.0];

  static Offset home(int slot, {required bool isEnemy}) {
    final x = _allyColumns[(slot - 1) ~/ 3];
    return Offset(isEnemy ? size.width - x : x, _lanes[(slot - 1) % 3]);
  }
}
