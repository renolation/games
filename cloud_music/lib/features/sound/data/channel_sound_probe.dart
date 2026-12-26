import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/equalizer.dart';
import '../domain/sound_settings.dart';

const _channel = MethodChannel('com.renolation.music/sound');

/// Hỏi máy có tạo được bộ chỉnh âm không, trước khi giao cho bộ phát. Bộ phát
/// gặp máy không hỗ trợ thì không mở được bài nào, kể cả khi đã tắt chỉnh âm.
Future<SoundCapabilities> probeSound() async {
  if (defaultTargetPlatform != TargetPlatform.android) {
    return SoundCapabilities.none;
  }
  try {
    final answer = await _channel
        .invokeMapMethod<String, Object?>('capabilities')
        .timeout(const Duration(seconds: 2));
    return SoundCapabilities(
      equalizer: layoutOf(answer?['equalizer']),
      canBoost: answer?['canBoost'] == true,
      canSkipSilence: true,
      canUseHighResolution: true,
    );
  } on Object catch (error) {
    debugPrint('Sound effects unavailable: $error');
    return const SoundCapabilities(
      canSkipSilence: true,
      canUseHighResolution: true,
    );
  }
}

/// Máy trả số liệu vô lý thì coi như không có bộ chỉnh âm.
@visibleForTesting
EqualizerLayout? layoutOf(Object? answer) {
  if (answer is! Map) return null;
  final frequencies = [
    if (answer['frequencies'] case final List<Object?> values)
      for (final value in values)
        if (value case final num hertz when hertz > 0) hertz.toDouble(),
  ];
  final (min, max) = (answer['minDb'], answer['maxDb']);
  if (frequencies.isEmpty || min is! num || max is! num) return null;
  if (min >= 0 || max <= 0) return null;
  for (var i = 1; i < frequencies.length; i++) {
    if (frequencies[i] <= frequencies[i - 1]) return null;
  }
  return EqualizerLayout(
    frequencies: frequencies,
    minDb: min.toDouble(),
    maxDb: max.toDouble(),
  );
}
