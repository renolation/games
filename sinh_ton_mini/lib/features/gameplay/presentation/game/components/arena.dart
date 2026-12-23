import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../domain/balance.dart';

/// Nền kẻ ô và đường biên của sân đấu.
class Arena extends Component {
  static const _gridStep = 50.0;
  static const _borderWidth = 4.0;

  final _gridPaint = Paint()..color = AppColors.card;
  final _borderPaint = Paint()
    ..color = AppColors.border
    ..style = PaintingStyle.stroke
    ..strokeWidth = _borderWidth;
  final _borderRect = const Rect.fromLTWH(
    0,
    0,
    Balance.arenaSize,
    Balance.arenaSize,
  ).deflate(_borderWidth / 2);

  @override
  void render(Canvas canvas) {
    const size = Balance.arenaSize;
    for (var d = _gridStep; d < size; d += _gridStep) {
      canvas
        ..drawLine(Offset(d, 0), Offset(d, size), _gridPaint)
        ..drawLine(Offset(0, d), Offset(size, d), _gridPaint);
    }
    canvas.drawRect(_borderRect, _borderPaint);
  }
}
