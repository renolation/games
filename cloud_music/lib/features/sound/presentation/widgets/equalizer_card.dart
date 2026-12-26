import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/layout.dart';
import '../../domain/equalizer.dart';

/// Các dải chỉnh âm, mỗi dải một thanh kéo dọc, nối nhau bằng đường cong.
class EqualizerCard extends StatelessWidget {
  const EqualizerCard({
    super.key,
    required this.layout,
    required this.gains,
    required this.isOn,
    required this.onChanged,
    required this.onChangeEnd,
  });

  static const _height = 180.0;

  /// Chừa hai đầu cho nút tròn không bị cắt.
  static const inset = 14.0;

  /// Đủ rộng để ngón tay không chạm nhầm dải bên cạnh.
  static const _minBandWidth = 48.0;

  final EqualizerLayout layout;
  final List<double> gains;
  final bool isOn;
  final void Function(int band, double gain) onChanged;
  final VoidCallback onChangeEnd;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.symmetric(vertical: 12),
    child: LayoutBuilder(
      builder: (context, box) {
        final wanted = _minBandWidth * gains.length;
        final content = _content(context);
        // Máy có nhiều dải thì cuộn ngang, không ép các dải sát nhau.
        return wanted <= box.maxWidth
            ? content
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(width: wanted, child: content),
              );
      },
    ),
  );

  Widget _content(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final colors = context.colors;
    Widget labels(List<String> values, TextStyle? style) => ExcludeSemantics(
      child: Row(
        children: [
          for (final value in values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(value, style: style),
                ),
              ),
            ),
        ],
      ),
    );
    return Column(
      children: [
        labels([
          for (final gain in gains) AppStrings.decibels(gain),
        ], text.titleMedium?.copyWith(fontSize: 13)),
        SizedBox(
          height: _height,
          child: CustomPaint(
            painter: _CurvePainter(
              layout: layout,
              gains: gains,
              line: isOn ? colors.accent : colors.control,
              fill: (isOn ? colors.accent : colors.control).withValues(
                alpha: 0.16,
              ),
              track: colors.outline,
              zero: colors.control,
            ),
            child: Row(
              children: [
                for (var i = 0; i < gains.length; i++)
                  Expanded(child: _band(i)),
              ],
            ),
          ),
        ),
        labels([
          for (final f in layout.frequencies) AppStrings.frequency(f),
        ], text.bodyMedium?.copyWith(fontSize: 13)),
      ],
    );
  }

  Widget _band(int index) {
    void moveTo(double y) {
      const travel = _height - inset * 2;
      final t = 1 - ((y - inset) / travel).clamp(0.0, 1.0);
      final gain = layout.minDb + (layout.maxDb - layout.minDb) * t;
      // Hít vào từng nửa dB, để về đúng 0 không phải canh tay.
      onChanged(index, (gain * 2).round() / 2);
    }

    void nudge(double by) {
      onChanged(index, layout.clamp(gains[index] + by));
      onChangeEnd();
    }

    return Semantics(
      slider: true,
      label: AppStrings.frequency(layout.frequencies[index]),
      value: AppStrings.decibels(gains[index]),
      increasedValue: AppStrings.decibels(layout.clamp(gains[index] + 1)),
      decreasedValue: AppStrings.decibels(layout.clamp(gains[index] - 1)),
      onIncrease: () => nudge(1),
      onDecrease: () => nudge(-1),
      child: GestureDetector(
        key: ValueKey('band-$index'),
        behavior: HitTestBehavior.opaque,
        onVerticalDragStart: (details) => moveTo(details.localPosition.dy),
        onVerticalDragUpdate: (details) => moveTo(details.localPosition.dy),
        onVerticalDragEnd: (_) => onChangeEnd(),
        onVerticalDragCancel: onChangeEnd,
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _CurvePainter extends CustomPainter {
  _CurvePainter({
    required this.layout,
    required this.gains,
    required this.line,
    required this.fill,
    required this.track,
    required this.zero,
  });

  final EqualizerLayout layout;
  final List<double> gains;
  final Color line;
  final Color fill;
  final Color track;
  final Color zero;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = EqualizerCard.inset;
    final width = size.width / gains.length;
    double yOf(double gain) {
      final t = (gain - layout.minDb) / (layout.maxDb - layout.minDb);
      return inset + (size.height - inset * 2) * (1 - t);
    }

    final zeroY = yOf(0);
    final points = [
      for (final (i, gain) in gains.indexed)
        Offset(width * (i + 0.5), yOf(gain)),
    ];

    final curve = Path()
      ..moveTo(0, points.first.dy)
      ..lineTo(points.first.dx, points.first.dy);
    for (var i = 1; i < points.length; i++) {
      final (a, b) = (points[i - 1], points[i]);
      final middle = (a.dx + b.dx) / 2;
      curve.cubicTo(middle, a.dy, middle, b.dy, b.dx, b.dy);
    }
    curve.lineTo(size.width, points.last.dy);
    final area = Path.from(curve)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = fill);

    final dash = Paint()
      ..color = zero
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, zeroY), Offset(x + 3, zeroY), dash);
    }

    final rail = Paint()
      ..color = track
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final level = Paint()
      ..color = line
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (final point in points) {
      canvas
        ..drawLine(
          Offset(point.dx, inset),
          Offset(point.dx, size.height - inset),
          rail,
        )
        ..drawLine(Offset(point.dx, zeroY), point, level);
    }
    canvas.drawPath(
      curve,
      Paint()
        ..color = line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (final point in points) {
      canvas.drawCircle(point, 10, Paint()..color = line);
    }
  }

  @override
  bool shouldRepaint(_CurvePainter old) =>
      old.gains != gains ||
      old.line != line ||
      old.track != track ||
      old.layout != layout;
}
