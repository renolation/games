import 'dart:ui';

import '../constants/app_colors.dart';

// Paint và Path tạo một lần để không cấp phát lại trong mỗi frame.
final _xpPaint = Paint()..color = AppColors.xp;

final _xpPath = Path()
  ..addPolygon(const [
    Offset(0, -7),
    Offset(6, 0),
    Offset(0, 7),
    Offset(-6, 0),
  ], true);

/// Vẽ viên XP với tâm tại gốc tọa độ của [canvas].
void drawXpOrb(Canvas canvas) => canvas.drawPath(_xpPath, _xpPaint);
