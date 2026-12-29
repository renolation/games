import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';

/// Con đường mười ải và cảnh vật quanh nó. Chương 1 là vườn đào, chương 2 là
/// trại Khăn Vàng; các chương sau dùng lại hai cảnh này với màu trời khác cho
/// tới khi có cảnh riêng.
class MapScene extends StatelessWidget {
  const MapScene({required this.chapter, required this.cleared, super.key});

  final int chapter;

  /// Số ải của chương này đã qua, 0-10.
  final int cleared;

  /// Khung tọa độ gốc trên canvas.
  static const size = Size(390, 374);

  /// Chỗ của mười ải, tính trong khung [size].
  static const path = [
    Offset(20, 368),
    Offset(70, 322),
    Offset(128, 290),
    Offset(190, 282),
    Offset(252, 250),
    Offset(262, 206),
    Offset(206, 178),
    Offset(204, 144),
    Offset(262, 114),
    Offset(334, 84),
  ];

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: size,
    painter: _ScenePainter(chapter: chapter, cleared: cleared),
  );
}

class _ScenePainter extends CustomPainter {
  const _ScenePainter({required this.chapter, required this.cleared});

  final int chapter;
  final int cleared;

  static const _skies = [
    [Color(0x42F4B2BA), Color(0x33B4D696)],
    [Color(0x57D69632), Color(0x4296541E)],
    [Color(0x4D8A8F99), Color(0x42603A2A)],
    [Color(0x4DB8553A), Color(0x424A2A20)],
    [Color(0x337FA6B8), Color(0x3390A86A)],
    [Color(0x4DC9A24B), Color(0x335A6A40)],
    [Color(0x57DCE8F0), Color(0x3D8AA8B8)],
    [Color(0x4DE07A3A), Color(0x42305A78)],
    [Color(0x3D9ABF7A), Color(0x4240664A)],
    [Color(0x57E05A2A), Color(0x424A2018)],
  ];
  static const _trees = [
    (40.0, 288.0, 1.0),
    (92.0, 260.0, 0.8),
    (318.0, 268.0, 1.0),
    (352.0, 322.0, 1.1),
    (150.0, 238.0, 0.75),
    (300.0, 164.0, 0.7),
    (140.0, 362.0, 1.05),
    (238.0, 344.0, 0.9),
    (166.0, 106.0, 0.6),
  ];
  static const _tents = [
    Offset(98, 250),
    Offset(324, 290),
    Offset(300, 342),
    Offset(318, 174),
  ];
  static const _flags = [
    Offset(44, 268),
    Offset(134, 234),
    Offset(352, 268),
    Offset(228, 340),
    Offset(150, 106),
  ];

  static final _ink = Paint()
    ..color = AppColors.ink
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas
      ..drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: _skies[(chapter - 1) % _skies.length],
          ).createShader(rect),
      )
      ..save()
      ..scale(
        size.width / MapScene.size.width,
        size.height / MapScene.size.height,
      );
    if (chapter.isOdd) {
      for (final (x, y, scale) in _trees) {
        _tree(canvas, x, y, scale);
      }
    } else {
      for (final tent in _tents) {
        _tent(canvas, tent);
      }
      for (final flag in _flags) {
        _flag(canvas, flag);
      }
    }
    for (final (index, point) in MapScene.path.indexed) {
      final dot = Rect.fromCenter(center: point, width: 14, height: 10);
      canvas
        ..drawOval(
          dot,
          Paint()
            ..color = index < cleared
                ? const Color(0xFF6FB79A)
                : index == cleared
                ? AppColors.gold
                : const Color(0xFF8D8979),
        )
        ..drawOval(dot, _ink);
    }
    canvas.restore();
  }

  void _tree(Canvas canvas, double x, double y, double scale) {
    final trunk = Paint()
      ..color = const Color(0xFF5A3A2A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final bloom = Paint()..color = const Color(0xFFE9A3AE);
    canvas
      ..save()
      ..translate(x, y)
      ..scale(scale)
      ..drawPath(
        Path()
          ..moveTo(-3, 0)
          ..quadraticBezierTo(0, -16, -2, -26)
          ..moveTo(-1, -14)
          ..lineTo(9, -24),
        trunk,
      );
    for (final (cx, cy, r) in const [
      (-13.0, -32.0, 12.0),
      (13.0, -31.0, 12.0),
      (0.0, -43.0, 14.0),
    ]) {
      canvas
        ..drawCircle(Offset(cx, cy), r, bloom)
        ..drawCircle(Offset(cx, cy), r, _ink);
    }
    final petal = Paint()..color = const Color(0xFFFBE3E4);
    for (final spot in const [
      Offset(-14, -34),
      Offset(4, -46),
      Offset(14, -31),
    ]) {
      canvas.drawCircle(spot, 2.5, petal);
    }
    canvas.restore();
  }

  void _tent(Canvas canvas, Offset at) {
    final cloth = Path()
      ..moveTo(at.dx - 24, at.dy)
      ..lineTo(at.dx, at.dy - 34)
      ..lineTo(at.dx + 24, at.dy)
      ..close();
    final door = Path()
      ..moveTo(at.dx - 7, at.dy)
      ..lineTo(at.dx, at.dy - 18)
      ..lineTo(at.dx + 7, at.dy)
      ..close();
    canvas
      ..drawPath(cloth, Paint()..color = const Color(0xFFD9A93A))
      ..drawPath(cloth, _ink)
      ..drawPath(door, Paint()..color = const Color(0xFF4A2A1C));
  }

  void _flag(Canvas canvas, Offset at) {
    final cloth = Path()
      ..moveTo(at.dx + 1, at.dy - 43)
      ..quadraticBezierTo(at.dx + 14, at.dy - 49, at.dx + 28, at.dy - 41)
      ..lineTo(at.dx + 28, at.dy - 19)
      ..quadraticBezierTo(at.dx + 14, at.dy - 26, at.dx + 1, at.dy - 19)
      ..close();
    canvas
      ..drawLine(
        at,
        at.translate(0, -44),
        Paint()
          ..color = AppColors.ink
          ..strokeWidth = 4,
      )
      ..drawPath(cloth, Paint()..color = const Color(0xFFE3B23C))
      ..drawPath(cloth, _ink);
  }

  @override
  bool shouldRepaint(_ScenePainter oldDelegate) =>
      oldDelegate.chapter != chapter || oldDelegate.cleared != cleared;
}
