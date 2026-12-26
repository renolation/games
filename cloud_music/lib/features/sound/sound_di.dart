import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/storage/key_value_store.dart';
import 'data/channel_sound_format.dart';
import 'domain/equalizer.dart';
import 'domain/sound_format.dart';
import 'domain/sound_settings.dart';

/// `bootstrap` hỏi máy rồi thay vào.
final soundCapabilitiesProvider = Provider<SoundCapabilities>(
  (ref) => SoundCapabilities.none,
);

final soundFormatProvider = Provider<SoundFormatReader>(
  (ref) => const ChannelSoundFormat(),
);

final soundProvider = NotifierProvider<SoundNotifier, SoundSettings>(
  SoundNotifier.new,
);

class SoundNotifier extends Notifier<SoundSettings> {
  static const _equalizer = 'sound.equalizer';
  static const _preset = 'sound.preset';
  static const _custom = 'sound.custom';
  static const _boost = 'sound.boost';
  static const _evenOut = 'sound.evenOut';
  static const _skipSilence = 'sound.skipSilence';
  static const _highResolution = 'sound.highResolution';

  KeyValueStore get _store => ref.read(keyValueStoreProvider);

  @override
  SoundSettings build() {
    final store = ref.watch(keyValueStoreProvider);
    const defaults = SoundSettings();
    return SoundSettings(
      isEqualizerOn: store.readBool(
        _equalizer,
        fallback: defaults.isEqualizerOn,
      ),
      preset:
          EqualizerPreset.values.asNameMap()[store.readString(_preset)] ??
          defaults.preset,
      customCurve: EqualizerCurve.decode(store.readString(_custom)),
      boostDb: (store.readIntOrNull(_boost) ?? defaults.boostDb).clamp(
        0,
        SoundSettings.maxBoostDb,
      ),
      evenOut: store.readBool(_evenOut, fallback: defaults.evenOut),
      skipSilence: store.readBool(_skipSilence, fallback: defaults.skipSilence),
      highResolution:
          ref.watch(soundCapabilitiesProvider).canUseHighResolution &&
          store.readBool(_highResolution, fallback: defaults.highResolution),
    );
  }

  void setEqualizerOn({required bool enabled}) {
    state = state.copyWith(isEqualizerOn: enabled);
    _store.write(_equalizer, enabled);
  }

  /// Chọn kiểu nào là muốn nghe kiểu đó, nên bật luôn bộ chỉnh âm.
  void selectPreset(EqualizerPreset preset) {
    state = state.copyWith(preset: preset);
    _store.write(_preset, preset.name);
    setEqualizerOn(enabled: true);
  }

  /// Kéo một dải: lấy đường đang dùng làm gốc rồi thành đường tự chỉnh.
  /// [save] là false trong lúc đang kéo, để không ghi liên tục.
  void setBand(int index, double gain, {required bool save}) {
    final layout = ref.read(soundCapabilitiesProvider).equalizer;
    if (layout == null) return;
    final gains = state.curve.gainsFor(layout)..[index] = layout.clamp(gain);
    final curve = EqualizerCurve({
      for (final (i, frequency) in layout.frequencies.indexed)
        frequency.round(): gains[i],
    });
    state = state.copyWith(
      isEqualizerOn: true,
      preset: EqualizerPreset.custom,
      customCurve: curve,
    );
    if (save) this.save();
  }

  void setBoost(int decibels, {required bool save}) {
    state = state.copyWith(
      boostDb: decibels.clamp(0, SoundSettings.maxBoostDb),
    );
    if (save) this.save();
  }

  void setEvenOut({required bool enabled}) {
    state = state.copyWith(evenOut: enabled);
    _store.write(_evenOut, enabled);
  }

  void setSkipSilence({required bool enabled}) {
    state = state.copyWith(skipSilence: enabled);
    _store.write(_skipSilence, enabled);
  }

  void setHighResolution({required bool enabled}) {
    state = state.copyWith(highResolution: enabled);
    _store.write(_highResolution, enabled);
  }

  /// Về đường phẳng và âm lượng gốc. Các công tắc giữ nguyên.
  void reset() {
    state = state.copyWith(
      preset: EqualizerPreset.flat,
      customCurve: EqualizerCurve.flat,
      boostDb: 0,
    );
    save();
  }

  void save() => _store
    ..write(_equalizer, state.isEqualizerOn)
    ..write(_preset, state.preset.name)
    ..write(_custom, state.customCurve.encode())
    ..write(_boost, state.boostDb);
}
