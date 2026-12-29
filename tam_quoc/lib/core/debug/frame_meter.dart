import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// In thời gian dựng khung hình ra log. Chỉ chạy khi mở app với
/// `--dart-define=FRAME_METER=true`.
class FrameMeter {
  FrameMeter(this._name);

  static const isOn = bool.fromEnvironment('FRAME_METER');

  final String _name;
  final _build = <int>[];
  final _raster = <int>[];

  void start() {
    if (isOn) SchedulerBinding.instance.addTimingsCallback(_add);
  }

  void stop() {
    if (!isOn) return;
    SchedulerBinding.instance.removeTimingsCallback(_add);
    if (_build.isEmpty) return;
    debugPrint(
      'FRAMES $_name: ${_build.length} frames, '
      'build ${_summary(_build)}, raster ${_summary(_raster)}',
    );
  }

  void _add(List<FrameTiming> timings) {
    for (final timing in timings) {
      _build.add(timing.buildDuration.inMicroseconds);
      _raster.add(timing.rasterDuration.inMicroseconds);
    }
  }

  static String _summary(List<int> values) {
    values.sort();
    String at(double part) =>
        (values[((values.length - 1) * part).round()] / 1000).toStringAsFixed(
          1,
        );
    final late = values.where((value) => value > 16600).length;
    return 'p50 ${at(0.5)} p95 ${at(0.95)} max ${at(1)} ms, over 16.6ms: $late';
  }
}
