import 'package:flutter/widgets.dart';

import '../drawing/game_art.dart';

/// Hình vẽ của một loại vũ khí, đồ hoặc chỉ số. Tên của nó luôn được ghi bằng
/// chữ ngay cạnh nên hình không cần nhãn riêng.
class GameIcon extends StatelessWidget {
  GameIcon(Enum type, {required this.size, super.key}) : art = GameArt.of(type);

  final GameArt art;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _ArtPainter(art));
}

class _ArtPainter extends CustomPainter {
  const _ArtPainter(this.art);

  final GameArt art;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    art.paint(canvas, size.shortestSide);
  }

  @override
  bool shouldRepaint(_ArtPainter old) => old.art != art;
}
