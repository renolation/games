import 'package:flutter/services.dart';

import '../domain/equalizer_filter.dart';
import '../domain/sound_format.dart';

/// Kênh của bản just_audio riêng, xem `packages/just_audio/RENOLATION.md`.
/// iOS không có kênh này nên mọi câu hỏi đều trả về null.
class ChannelSoundFormat implements SoundFormatReader {
  const ChannelSoundFormat();

  static const _channel = MethodChannel('com.renolation.music/sound_format');

  /// Chỉ có tác dụng với bộ phát tạo sau đó.
  Future<void> setHighResolution({required bool enabled}) =>
      _call<void>('setHighResolution', enabled);

  /// Nghe thấy sau chừng nửa giây. Bộ phát tạo sau đó cũng dùng.
  Future<void> setEqualizer(
    List<EqualizerFilter> filters, {
    required double? preampDb,
    required int boostDb,
  }) => _call<void>('setEqualizer', {
    'filters': [for (final filter in filters) ...filter.toNumbers()],
    'preamp': preampDb,
    'boost': boostDb,
  });

  @override
  Future<SoundFormat?> file(Uri source) async => _formatOf(
    await _call<Map<Object?, Object?>>(
      'file',
      source.toString(),
    ).timeout(const Duration(seconds: 3), onTimeout: () => null),
  );

  @override
  Future<SoundFormat?> output() async =>
      _formatOf(await _call<Map<Object?, Object?>>('output'));

  Future<T?> _call<T>(String method, [Object? argument]) async {
    try {
      return await _channel.invokeMethod<T>(method, argument);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static SoundFormat? _formatOf(Map<Object?, Object?>? answer) {
    if (answer == null) return null;
    int? number(String key) => switch (answer[key]) {
      final int value when value > 0 => value,
      _ => null,
    };
    return SoundFormat(
      sampleRate: number('sampleRate'),
      bits: number('bits'),
      isFloat: answer['isFloat'] == true,
    );
  }
}
