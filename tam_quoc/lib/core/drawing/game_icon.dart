import 'package:flutter/widgets.dart';

import '../entities/game_resource.dart';
import 'svg_path.dart';

part 'game_icon_data.dart';

/// Một lớp của biểu tượng: đường, màu tô và màu viền.
class IconLayer {
  const IconLayer(
    this.data, {
    required this.fill,
    required this.stroke,
    required this.strokeWidth,
  });

  final String data;
  final int? fill;
  final int? stroke;
  final double strokeWidth;
}

/// Biểu tượng vẽ bằng nét mực, lấy từ canvas.
enum GameIcon {
  city,
  camp,
  bag,
  helmet,
  swords,
  gift,
  calendar,
  crown,
  mail,
  scroll,
  chest,
  video,
  gold,
  jade,
  exp,
  recruitOrder,
  breakthroughPill,
  weapon,
  armor,
  headgear,
  boots,
  shard,
  gear,
  ember,
  water,
  fan,
  drum,
  book;

  static GameIcon of(GameResource resource) => switch (resource) {
    GameResource.merit => fan,
    _ => values.byName(resource.name),
  };

  static const _viewSize = 48.0;

  /// Đọc chuỗi path một lần cho mỗi biểu tượng.
  static final _cache = <GameIcon, List<(Paint, Path)>>{};

  void paint(Canvas canvas, double size) {
    final layers = _cache[this] ??= _build();
    canvas
      ..save()
      ..scale(size / _viewSize);
    for (final (paint, path) in layers) {
      canvas.drawPath(path, paint);
    }
    canvas.restore();
  }

  List<(Paint, Path)> _build() {
    final layers = <(Paint, Path)>[];
    for (final layer in _iconLayers[this]!) {
      final path = parseSvgPath(layer.data);
      if (layer.fill case final fill?) {
        layers.add((Paint()..color = Color(fill), path));
      }
      if (layer.stroke case final stroke?) {
        layers.add((
          Paint()
            ..color = Color(stroke)
            ..style = PaintingStyle.stroke
            ..strokeWidth = layer.strokeWidth
            ..strokeJoin = StrokeJoin.round
            ..strokeCap = StrokeCap.round,
          path,
        ));
      }
    }
    return layers;
  }
}

/// Hình trang trí: tên luôn được ghi bằng chữ hoặc nhãn ở widget bọc ngoài.
class GameIconView extends StatelessWidget {
  const GameIconView(this.icon, {required this.size, super.key});

  final GameIcon icon;
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _GameIconPainter(icon));
}

class _GameIconPainter extends CustomPainter {
  const _GameIconPainter(this.icon);

  final GameIcon icon;

  @override
  void paint(Canvas canvas, Size size) => icon.paint(canvas, size.width);

  @override
  bool shouldRepaint(_GameIconPainter oldDelegate) => oldDelegate.icon != icon;
}
