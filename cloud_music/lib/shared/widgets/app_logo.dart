import 'package:material_ui/material_ui.dart';

/// Logo của app, cùng hình và màu với `tool/store/icon.svg`. Màu cố định ở cả
/// hai theme vì là hình nhận diện, không phải màu giao diện.
class AppLogo extends StatelessWidget {
  const AppLogo({required this.size, super.key});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.2),
      child: CustomPaint(size: Size.square(size), painter: const _Logo()),
    ),
  );
}

class _Logo extends CustomPainter {
  const _Logo();

  static const _wall = Color(0xFFF2A33A);
  static const _shelf = Color(0xFF7A2E12);
  static const _letter = Color(0xFFF9E4C8);
  static const _vinyl = Color(0xFF121413);
  static const _groove = Color(0xFF3F4643);
  static const _label = Color(0xFFFF7A45);
  static const _center = Offset(288, 210);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 512);
    Paint fill(Color color) => Paint()..color = color;
    final groove = Paint()
      ..color = _groove
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    final letter = Path()
      ..moveTo(125, 96)
      ..lineTo(288, 96)
      ..arcToPoint(
        const Offset(340.5, 311.2),
        radius: const Radius.circular(114),
      )
      ..lineTo(417, 405)
      ..quadraticBezierTo(424, 416, 411, 416)
      ..lineTo(336, 416)
      ..quadraticBezierTo(328, 416, 323, 410)
      ..lineTo(246, 324)
      ..lineTo(194, 324)
      ..lineTo(194, 409)
      ..quadraticBezierTo(194, 416, 187, 416)
      ..lineTo(125, 416)
      ..quadraticBezierTo(118, 416, 118, 409)
      ..lineTo(118, 103)
      ..quadraticBezierTo(118, 96, 125, 96)
      ..close();
    canvas
      ..drawRect(const Rect.fromLTWH(0, 0, 512, 512), fill(_wall))
      ..drawRect(const Rect.fromLTWH(0, 330, 512, 182), fill(_shelf))
      ..drawPath(letter, fill(_letter))
      ..drawCircle(_center, 84, fill(_vinyl))
      ..drawCircle(_center, 66, groove)
      ..drawCircle(_center, 50, groove)
      ..drawCircle(_center, 32, fill(_label))
      ..drawCircle(_center, 9, fill(_vinyl));
  }

  @override
  bool shouldRepaint(_Logo oldDelegate) => false;
}
