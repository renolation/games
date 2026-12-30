import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/drawing/game_icon.dart';
import '../../domain/entities/stage.dart';

/// Con đường mười lăm ải và cảnh vật quanh nó. Chương 1 là vườn đào, chương 2 là
/// trại Khăn Vàng; các chương sau dùng lại hai cảnh này với màu trời khác cho
/// tới khi có cảnh riêng.
class MapScene extends StatelessWidget {
  const MapScene({required this.chapter, required this.cleared, super.key});

  final int chapter;

  /// Số ải của chương này đã qua.
  final int cleared;

  /// Khung tọa độ gốc trên canvas.
  static const size = Size(390, 374);

  /// Chỗ của từng ải, tính trong khung [size]. Đi vòng để ải đang đứng và trùm
  /// không nằm dưới hai nút tròn ở góc trên.
  static const path = [
    Offset(26, 356),
    Offset(76, 330),
    Offset(130, 312),
    Offset(188, 306),
    Offset(246, 298),
    Offset(300, 276),
    Offset(338, 240),
    Offset(304, 206),
    Offset(248, 196),
    Offset(190, 190),
    Offset(134, 178),
    Offset(92, 146),
    Offset(122, 108),
    Offset(184, 92),
    Offset(256, 90),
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
    (30.0, 302.0, 0.9),
    (348.0, 330.0, 1.1),
    (296.0, 344.0, 0.85),
    (224.0, 368.0, 0.85),
    (132.0, 268.0, 1.0),
    (222.0, 254.0, 0.85),
    (40.0, 226.0, 1.0),
    (352.0, 176.0, 0.8),
    (190.0, 150.0, 0.7),
  ];
  static const _tents = [
    Offset(132, 262),
    Offset(326, 334),
    Offset(222, 350),
    Offset(40, 218),
  ];
  static const _flags = [
    Offset(28, 298),
    Offset(214, 254),
    Offset(280, 342),
    Offset(346, 182),
    Offset(186, 146),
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
    canvas.drawPath(
      Path()..addPolygon(MapScene.path, false),
      Paint()
        ..color = const Color(0x8CE0C48E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    for (final (index, point) in MapScene.path.indexed) {
      final isBoss = index == Stage.perChapter - 1;
      final isGuarded = Stage.isGuarded(index + 1);
      final dot = Rect.fromCenter(
        center: point,
        width: isBoss
            ? 26
            : isGuarded
            ? 20
            : 14,
        height: isBoss
            ? 18
            : isGuarded
            ? 14
            : 10,
      );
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
      if (isBoss) _pennant(canvas, point, AppColors.red);
      if (isGuarded) _pennant(canvas, point, AppColors.teal);
      if (index >= cleared && Stage.isRewarding(index + 1)) {
        _gift(canvas, point, isBoss ? 26 : 20);
      }
    }
    canvas.restore();
  }

  /// Rương quà nằm cạnh ải chưa qua, để người chơi thấy trước mà cố.
  void _gift(Canvas canvas, Offset at, double size) {
    canvas
      ..save()
      ..translate(at.dx - 13 - size * 0.7, at.dy - size * 0.95);
    GameIcon.chest.paint(canvas, size);
    canvas.restore();
  }

  /// Cờ nhỏ cắm ở chỗ tướng canh ải và trùm.
  void _pennant(Canvas canvas, Offset at, Color color) {
    final cloth = Path()
      ..moveTo(at.dx + 1, at.dy - 30)
      ..relativeLineTo(17, 5)
      ..relativeLineTo(-17, 7)
      ..close();
    canvas
      ..drawLine(at.translate(0, -4), at.translate(0, -30), _ink)
      ..drawPath(cloth, Paint()..color = color)
      ..drawPath(cloth, _ink);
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
