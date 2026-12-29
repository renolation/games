import 'dart:math';
import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

import 'ink_layers.dart';
import 'ink_math.dart';

/// Lớp mỏng trên [Canvas] cho hình vẽ kiểu mực: nét cọ thon hai đầu, quầng
/// sáng, độ mờ và kiểu trộn cộng dồn theo [save]/[restore].
class InkCanvas {
  InkCanvas(this.canvas);

  final Canvas canvas;

  /// Độ mờ áp lên mọi thứ vẽ sau đó, cho tới [restore].
  double alpha = 1;

  /// Cộng màu vào nền thay vì đè lên: dùng cho lửa, tia sáng.
  bool isAdditive = false;

  final _saved = <(double, bool)>[];
  final _paint = Paint();

  void save() {
    _saved.add((alpha, isAdditive));
    canvas.save();
  }

  void restore() {
    canvas.restore();
    final (savedAlpha, wasAdditive) = _saved.removeLast();
    alpha = savedAlpha;
    isAdditive = wasAdditive;
  }

  /// Vẽ trong một khung riêng rồi trả mọi thiết lập về như cũ.
  void scoped(void Function() draw) {
    save();
    draw();
    restore();
  }

  void translate(Offset offset) => canvas.translate(offset.dx, offset.dy);
  void scale(double x, [double? y]) => canvas.scale(x, y ?? x);
  void rotate(double angle) => canvas.rotate(angle);

  Paint _fill(Color color, [Shader? shader]) => _paint
    ..style = PaintingStyle.fill
    ..blendMode = isAdditive ? BlendMode.plus : BlendMode.srcOver
    ..color = color.withValues(alpha: clamp01(color.a * alpha))
    ..shader = shader
    ..filterQuality = FilterQuality.medium;

  Paint _stroke(double width, Color color, [Shader? shader]) =>
      _fill(color, shader)
        ..style = PaintingStyle.stroke
        ..strokeWidth = width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

  void fill(Path path, Color color) => canvas.drawPath(path, _fill(color));

  void fillShader(Path path, Shader shader) =>
      canvas.drawPath(path, _fill(_opaque, shader));

  void stroke(Path path, double width, Color color) =>
      canvas.drawPath(path, _stroke(width, color));

  void line(Offset from, Offset to, double width, Color color) =>
      canvas.drawLine(from, to, _stroke(width, color));

  void rect(Rect rect, Color color) => canvas.drawRect(rect, _fill(color));

  void rectShader(Rect rect, Shader shader) =>
      canvas.drawRect(rect, _fill(_opaque, shader));

  void oval(Offset center, double rx, double ry, Color color) =>
      canvas.drawOval(
        Rect.fromCenter(center: center, width: rx * 2, height: ry * 2),
        _fill(color),
      );

  void ring(Offset center, double radius, double width, Color color) =>
      canvas.drawCircle(center, radius, _stroke(width, color));

  void discShader(Offset center, double radius, Shader shader) =>
      canvas.drawCircle(center, radius, _fill(_opaque, shader));

  /// Quầng sáng tròn, luôn cộng màu.
  void glow(Offset center, double radius, Color color, [double strength = 1]) {
    if (strength <= 0) return;
    final wasAdditive = isAdditive;
    isAdditive = true;
    canvas.drawCircle(
      center,
      radius,
      _fill(
        _opaque.withValues(alpha: clamp01(strength)),
        Gradient.radial(center, radius, [
          for (final level in _glowFalloff)
            color.withValues(alpha: color.a * level),
        ], _glowStops),
      ),
    );
    isAdditive = wasAdditive;
  }

  /// Nét cọ đi qua [points], rộng nhất [width]. [startWidth] và [endWidth] là
  /// phần bề rộng còn lại ở hai đầu, từ 0 (nhọn) tới 1.
  void brush(
    List<Offset> points,
    double width,
    Color color, [
    double startWidth = 0.1,
    double endWidth = 0,
  ]) => canvas.drawPath(
    brushPath(points, width, startWidth, endWidth),
    _fill(color),
  );

  static Path brushPath(
    List<Offset> points,
    double width, [
    double startWidth = 0.1,
    double endWidth = 0,
  ]) {
    final count = points.length;
    final outline = Float32List(count * 4);
    for (var i = 0; i < count; i++) {
      final before = points[max(0, i - 1)];
      final after = points[min(count - 1, i + 1)];
      final k = i / (count - 1);
      final dx = after.dx - before.dx;
      final dy = after.dy - before.dy;
      var length = sqrt(dx * dx + dy * dy);
      if (length == 0) length = 1;
      final half =
          width *
          min(1, startWidth + sin(pi * min(0.5, k * 1.6))) *
          lerp(1, endWidth, pow(k, 1.6).toDouble()) /
          2 /
          length;
      final point = points[i];
      outline[i * 2] = point.dx - dy * half;
      outline[i * 2 + 1] = point.dy + dx * half;
      final mirrored = (count * 2 - 1 - i) * 2;
      outline[mirrored] = point.dx + dy * half;
      outline[mirrored + 1] = point.dy - dx * half;
    }
    final path = Path()..moveTo(outline[0], outline[1]);
    for (var i = 2; i < outline.length; i += 2) {
      path.lineTo(outline[i], outline[i + 1]);
    }
    return path..close();
  }

  void layer(InkLayer layer, [Offset at = Offset.zero]) => canvas.drawImageRect(
    layer.image,
    Rect.fromLTWH(
      0,
      0,
      layer.image.width.toDouble(),
      layer.image.height.toDouble(),
    ),
    (at - layer.origin) & layer.size,
    _fill(_opaque),
  );

  void image(Image image, Rect target) => canvas.drawImageRect(
    image,
    Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    target,
    _fill(_opaque),
  );

  void vertices(Vertices vertices, Shader shader) =>
      canvas.drawVertices(vertices, BlendMode.srcOver, _fill(_opaque, shader));

  static const _opaque = Color(0xFFFFFFFF);

  /// Sáng tắt nhanh từ tâm ra, để quầng không phủ mờ cả nền.
  static const _glowFalloff = [1.0, 0.5625, 0.25, 0.0625, 0.0];
  static const _glowStops = [0.0, 0.25, 0.5, 0.75, 1.0];
}

Shader linearShader(Offset from, Offset to, List<Color> colors) =>
    Gradient.linear(from, to, colors, [
      for (var i = 0; i < colors.length; i++) i / (colors.length - 1),
    ]);

/// Chữ có nhiều lớp viền, dựng một lần rồi vẽ lại nhiều khung hình.
class InkText {
  InkText(
    String text, {
    required TextStyle style,
    List<(double, Color)> outlines = const [],
    List<Color>? gradient,
  }) {
    TextPainter build(Paint paint) => TextPainter(
      text: TextSpan(
        text: text,
        style: style.merge(TextStyle(foreground: paint)),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    for (final (width, color) in outlines) {
      _painters.add(
        build(
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..strokeJoin = StrokeJoin.round
            ..color = color,
        ),
      );
    }
    final size = style.fontSize!;
    final baseline = build(Paint())
        .computeDistanceToActualBaseline(TextBaseline.alphabetic);
    _painters.add(
      build(
        gradient == null
            ? (Paint()..color = style.color!)
            : (Paint()
                ..shader = linearShader(
                  Offset(0, baseline - size * 0.78),
                  Offset(0, baseline + size * 0.12),
                  gradient,
                )),
      ),
    );
    _baseline = baseline;
  }

  final _painters = <TextPainter>[];
  late final double _baseline;

  /// Bề rộng của chữ, chưa kể viền.
  double get width => _painters.last.width;

  /// Vẽ với đường chân chữ đi qua [at], canh giữa theo chiều ngang.
  void paintCentered(Canvas canvas, Offset at) =>
      paintLeft(canvas, at - Offset(width / 2, 0));

  void paintLeft(Canvas canvas, Offset at) {
    // Dời khung vẽ thay vì dời chữ: màu chuyển của chữ tính theo khung vẽ.
    canvas
      ..save()
      ..translate(at.dx, at.dy - _baseline);
    for (final painter in _painters) {
      painter.paint(canvas, Offset.zero);
    }
    canvas.restore();
  }

  void dispose() {
    for (final painter in _painters) {
      painter.dispose();
    }
  }
}
