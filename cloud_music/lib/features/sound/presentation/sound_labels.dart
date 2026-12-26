import '../../../core/constants/app_strings.dart';
import '../domain/equalizer.dart';
import '../domain/sound_settings.dart';

extension EqualizerPresetLabel on EqualizerPreset {
  String get label => switch (this) {
    EqualizerPreset.custom => AppStrings.presetCustom,
    EqualizerPreset.flat => AppStrings.presetFlat,
    EqualizerPreset.bass => AppStrings.presetBass,
    EqualizerPreset.vocal => AppStrings.presetVocal,
    EqualizerPreset.acoustic => AppStrings.presetAcoustic,
    EqualizerPreset.rock => AppStrings.presetRock,
  };
}

/// Tóm tắt cho dòng ở màn Cài đặt: "Bass, volume evened out".
String soundSummary(
  SoundSettings settings,
  SoundCapabilities capabilities, {
  required bool hasGain,
}) {
  if (settings.highResolution) return AppStrings.highResolution;
  final parts = [
    if (capabilities.equalizer != null && settings.isEqualizerOn)
      settings.preset.label,
    if (capabilities.canBoost && settings.boostDb > 0)
      AppStrings.boosted(settings.boostDb),
    if (hasGain && settings.evenOut) AppStrings.volumeEvened,
    if (capabilities.canSkipSilence && settings.skipSilence)
      AppStrings.silenceSkipped,
  ];
  if (parts.isEmpty) return AppStrings.soundOff;
  final text = parts.join(', ');
  return text[0].toUpperCase() + text.substring(1);
}
