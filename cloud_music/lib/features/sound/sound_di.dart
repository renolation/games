import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/storage/key_value_store.dart';
import 'data/channel_profile_file_picker.dart';
import 'data/channel_sound_format.dart';
import 'domain/equalizer.dart';
import 'domain/equalizer_filter.dart';
import 'domain/headphone_profile.dart';
import 'domain/profile_file_picker.dart';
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
  static const _preventClipping = 'sound.preventClipping';
  static const _profile = 'sound.profile';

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
      preventClipping: store.readBool(
        _preventClipping,
        fallback: defaults.preventClipping,
      ),
      profileName: switch (store.readString(_profile)) {
        null || '' => null,
        final name => name,
      },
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

  void setPreventClipping({required bool enabled}) {
    state = state.copyWith(preventClipping: enabled);
    _store.write(_preventClipping, enabled);
  }

  /// Null là chỉ dùng đường tự chỉnh. Chọn tai nghe thì bật luôn bộ chỉnh âm.
  void selectProfile(String? name) {
    state = state.copyWith(profileName: () => name);
    _store.write(_profile, name ?? '');
    if (name != null) setEqualizerOn(enabled: true);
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

final profileFilePickerProvider = Provider<ProfileFilePicker>(
  (ref) => const ChannelProfileFilePicker(),
);

/// Các cấu hình tai nghe đã nhập, xếp theo tên.
final headphoneProfilesProvider =
    NotifierProvider<HeadphoneProfilesNotifier, List<HeadphoneProfile>>(
      HeadphoneProfilesNotifier.new,
    );

class HeadphoneProfilesNotifier extends Notifier<List<HeadphoneProfile>> {
  static const _key = 'sound.profiles';

  @override
  List<HeadphoneProfile> build() => HeadphoneProfile.decodeAll(
    ref.watch(keyValueStoreProvider).readString(_key),
  );

  /// Nhập xong thì dùng luôn. Null khi người dùng không chọn file nào. Ném
  /// [FormatException] khi file không đúng dạng.
  Future<HeadphoneProfile?> import() async {
    final file = await ref.read(profileFilePickerProvider).pick();
    if (file == null) return null;
    final profile = HeadphoneProfile.parse(
      file.name,
      utf8.decode(file.bytes, allowMalformed: true),
    );
    _save(
      [...state.where((p) => p.name != profile.name), profile]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase())),
    );
    ref.read(soundProvider.notifier).selectProfile(profile.name);
    return profile;
  }

  void remove(HeadphoneProfile profile) {
    if (ref.read(soundProvider).profileName == profile.name) {
      ref.read(soundProvider.notifier).selectProfile(null);
    }
    _save([...state.where((p) => p.name != profile.name)]);
  }

  void _save(List<HeadphoneProfile> profiles) {
    state = profiles;
    ref
        .read(keyValueStoreProvider)
        .write(_key, HeadphoneProfile.encodeAll(profiles));
  }
}

final headphoneProfileProvider = Provider<HeadphoneProfile?>((ref) {
  final name = ref.watch(soundProvider.select((s) => s.profileName));
  return ref
      .watch(headphoneProfilesProvider)
      .where((profile) => profile.name == name)
      .firstOrNull;
});

/// Cấu hình tai nghe trước, rồi đường tự chỉnh. Trống khi bộ chỉnh âm tắt.
final equalizerFiltersProvider = Provider<List<EqualizerFilter>>((ref) {
  final layout = ref.watch(soundCapabilitiesProvider).equalizer;
  final (isOn, curve) = ref.watch(
    soundProvider.select((s) => (s.isEqualizerOn, s.curve)),
  );
  if (!isOn || layout == null) return const [];
  return [
    ...?ref.watch(headphoneProfileProvider)?.filters,
    ...layout.filtersFor(curve.gainsFor(layout)),
  ];
});
