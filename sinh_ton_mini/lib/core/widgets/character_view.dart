import 'package:flutter/widgets.dart';

/// Vẽ một nhân vật (xem `character_drawings.dart`) ở giữa một ô vuông.
class CharacterView extends StatelessWidget {
  const CharacterView({required this.draw, required this.size, super.key});

  final void Function(Canvas canvas) draw;
  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _Painter(draw));
  }
}

class _Painter extends CustomPainter {
  _Painter(this.draw);

  final void Function(Canvas canvas) draw;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    draw(canvas);
  }

  @override
  bool shouldRepaint(_Painter oldDelegate) => oldDelegate.draw != draw;
}
