import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../domain/equalizer.dart';
import '../domain/sound_settings.dart';

const _channel = MethodChannel('com.renolation.music/sound');

/// Hỏi máy có tăng âm lượng được không, trước khi giao cho bộ phát. Bộ phát gặp
/// máy không hỗ trợ thì không mở được bài nào, kể cả khi đã tắt phần này. Các
/// phần còn lại do app tự làm nên máy Android nào cũng có.
Future<SoundCapabilities> probeSound() async {
  if (defaultTargetPlatform != TargetPlatform.android) {
    return SoundCapabilities.none;
  }
  var canBoost = false;
  try {
    final answer = await _channel
        .invokeMapMethod<String, Object?>('capabilities')
        .timeout(const Duration(seconds: 2));
    canBoost = answer?['canBoost'] == true;
  } on Object catch (error) {
    debugPrint('Volume boost unavailable: $error');
  }
  return SoundCapabilities(
    equalizer: EqualizerLayout.tenBands,
    canBoost: canBoost,
    canSkipSilence: true,
    canUseHighResolution: true,
  );
}
