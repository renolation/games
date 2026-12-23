import 'dart:ui';

import '../constants/app_colors.dart';

// Dùng chung cho trang chủ và component Flame. Paint và Path tạo một lần để
// không cấp phát lại trong mỗi frame.
final _playerPaint = Paint()..color = AppColors.primary;
final _slimePaint = Paint()..color = AppColors.slime;
final _batPaint = Paint()..color = AppColors.bat;
final _giantPaint = Paint()..color = AppColors.danger;
final _xpPaint = Paint()..color = AppColors.xp;
final _eyePaint = Paint()..color = AppColors.background;

final _slimePath = Path()
  ..moveTo(-16, 14)
  ..cubicTo(-16, -4, -10, -14, 0, -14)
  ..cubicTo(10, -14, 16, -4, 16, 14)
  ..close();

final _batPath = Path()
  ..addPolygon(const [
    Offset(-22, -12),
    Offset(0, -2),
    Offset(22, -12),
    Offset(16, 4),
    Offset(6, 2),
    Offset(0, 12),
    Offset(-6, 2),
    Offset(-16, 4),
  ], true);

final _giantBody = RRect.fromRectAndRadius(
  Rect.fromCenter(center: Offset.zero, width: 52, height: 52),
  const Radius.circular(12),
);

final _xpPath = Path()
  ..addPolygon(const [
    Offset(0, -7),
    Offset(6, 0),
    Offset(0, 7),
    Offset(-6, 0),
  ], true);

/// Các hàm dưới đây vẽ nhân vật với tâm tại gốc tọa độ của [canvas].
void drawPlayer(Canvas canvas, double radius) {
  canvas
    ..drawCircle(Offset.zero, radius, _playerPaint)
    ..drawCircle(const Offset(-7, -4), 3.5, _eyePaint)
    ..drawCircle(const Offset(7, -4), 3.5, _eyePaint);
}

void drawXpOrb(Canvas canvas) => canvas.drawPath(_xpPath, _xpPaint);

void drawSlime(Canvas canvas) => canvas.drawPath(_slimePath, _slimePaint);

void drawBat(Canvas canvas) => canvas.drawPath(_batPath, _batPaint);

void drawGiant(Canvas canvas) {
  canvas
    ..drawRRect(_giantBody, _giantPaint)
    ..drawRect(const Rect.fromLTWH(-14, -8, 8, 4), _eyePaint)
    ..drawRect(const Rect.fromLTWH(6, -8, 8, 4), _eyePaint);
}
