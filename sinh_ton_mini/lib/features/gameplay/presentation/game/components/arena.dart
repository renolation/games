import 'dart:ui';

import 'package:flame/components.dart';

import '../../../../../core/constants/app_colors.dart';
import '../../../domain/balance.dart';

/// Nền sân lát bằng ảnh của bản đồ và đường biên của sân đấu.
class Arena extends Component {
  Arena(this._ground);

  static const _borderWidth = 4.0;

  final Image _ground;
  final _groundPaint = Paint()..filterQuality = FilterQuality.medium;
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
    const tile = Balance.groundTile;
    final src = Rect.fromLTWH(
      0,
      0,
      _ground.width.toDouble(),
      _ground.height.toDouble(),
    );
    for (var x = 0.0; x < size; x += tile) {
      for (var y = 0.0; y < size; y += tile) {
        canvas.drawImageRect(
          _ground,
          src,
          Rect.fromLTWH(x, y, tile, tile),
          _groundPaint,
        );
      }
    }
    canvas.drawRect(_borderRect, _borderPaint);
  }
}
