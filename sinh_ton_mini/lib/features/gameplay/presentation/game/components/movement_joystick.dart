import 'dart:math';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/widgets.dart' show EdgeInsets;

import '../../../../../core/constants/app_colors.dart';

/// Cần ảo ở góc trái dưới. [bottomInset] là phần đáy màn hình bị thanh điều
/// hướng của hệ thống chiếm.
class MovementJoystick extends JoystickComponent {
  MovementJoystick({required double bottomInset})
    : super(
        knob: CircleComponent(
          radius: 24,
          paint: Paint()..color = AppColors.joystick,
        ),
        background: CircleComponent(
          radius: 57,
          paint: Paint()
            ..color = AppColors.joystick
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3,
        ),
        margin: EdgeInsets.only(left: 33, bottom: max(47, bottomInset + 16)),
      );

  /// Chiều cao phần đáy màn hình bị cần ảo che, theo pixel màn hình.
  double get coveredHeight => margin!.bottom + height;

  /// Ghi hướng đang kéo vào [out], độ dài từ 0 đến 1.
  void readDirection(Vector2 out) {
    out
      ..setFrom(delta)
      ..scale(1 / knobRadius);
  }
}
