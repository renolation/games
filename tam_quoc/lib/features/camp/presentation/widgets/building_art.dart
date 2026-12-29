import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/drawing/svg_path.dart';
import '../../domain/entities/camp.dart';

/// Hình tạm của một công trình, mỗi công trình một màu mái.
class BuildingArt extends StatelessWidget {
  const BuildingArt(this.building, {super.key});

  final Building building;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: _BuildingPainter.viewWidth / _BuildingPainter.viewHeight,
    child: CustomPaint(painter: _BuildingPainter(building)),
  );
}

class _BuildingPainter extends CustomPainter {
  const _BuildingPainter(this.building);

  final Building building;

  static const viewWidth = 300.0;
  static const viewHeight = 214.0;

  static final _base = parseSvgPath('M30 186L150 206L270 186L270 172L30 172Z');
  static final _wall = parseSvgPath('M52 96L248 96L248 178L52 178Z');
  static final _roof = [
    parseSvgPath('M20 102Q52 88 68 52L232 52Q248 88 280 102Z'),
    parseSvgPath('M78 52Q96 40 104 20L196 20Q204 40 222 52Z'),
  ];
  static final _ridge = parseSvgPath('M98 20L202 20');
  static final _trim = parseSvgPath('M36 98L264 98M84 52L216 52');
  static final _pillars = parseSvgPath('M70 104L70 176M230 104L230 176');
  static final _door = parseSvgPath(
    'M124 178L124 120Q150 100 176 120L176 178Z',
  );
  static final _windows = parseSvgPath(
    'M86 118L112 118L112 152L86 152ZM188 118L214 118L214 152L188 152Z',
  );
  static final _tiles = parseSvgPath(
    'M96 60L86 98M124 60L120 98M150 60L150 98M176 60L180 98M204 60L214 98',
  );

  static (Color, Color) _colors(Building building) => switch (building) {
    Building.hall => (AppColors.ribbon, const Color(0xFFE2D2A6)),
    Building.barracks => (const Color(0xFF6B4327), const Color(0xFFD8C494)),
    Building.forge => (const Color(0xFF3F4B52), const Color(0xFFCFA57C)),
    Building.shop => (const Color(0xFF2F6B4C), const Color(0xFFE6D3A0)),
  };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / viewWidth);
    final (roof, wall) = _colors(building);
    Paint fill(Color color) => Paint()..color = color;
    Paint line(Color color, double width) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = width;
    final ink = line(AppColors.ink, 2.5);
    void block(Path path, Color color) => canvas
      ..drawPath(path, fill(color))
      ..drawPath(path, ink);

    canvas.drawOval(
      Rect.fromCenter(center: const Offset(150, 196), width: 280, height: 32),
      fill(const Color(0x73141814)),
    );
    block(_base, const Color(0xFFA39878));
    block(_wall, wall);
    for (final path in _roof) {
      block(path, roof);
    }
    canvas
      ..drawPath(_tiles, line(const Color(0x731C1712), 2))
      ..drawPath(_ridge, line(AppColors.gold, 7))
      ..drawPath(_trim, line(AppColors.gold, 3))
      ..drawPath(_pillars, line(const Color(0xFF7D2A20), 11));
    block(_door, AppColors.ink);
    block(_windows, AppColors.star);
  }

  @override
  bool shouldRepaint(_BuildingPainter old) => old.building != building;
}
