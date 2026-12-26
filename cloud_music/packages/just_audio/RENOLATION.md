# Changes to just_audio 0.10.6

This is a copy of [just_audio 0.10.6](https://pub.dev/packages/just_audio/versions/0.10.6) under its
own licence (`LICENSE`), without `example/` and `test/`. The Dart and Apple code is unchanged.
Changes in existing files are marked `Renolation Music`:

- `android/build.gradle.kts`: Media3 1.6.1 instead of 1.4.1, minSdk 21, JUnit for the tests.
- `AudioPlayer.java`: uses the two factories below, reports unsupported DSD with its own code, and leaves `AndroidLoudnessEnhancer` to `VolumeBoost`.
- `JustAudioPlugin.java`: registers `SoundFormatHandler`.

New files, all in `android/src/main/java/com/ryanheise/just_audio/`:

- `HighResolutionOutput`, `PcmConversion`: 24-bit output.
- `ParametricEqualizer`, `EqualizerProcessor`: bell and shelf filters. The processor handles 16-bit output, `HighResolutionOutput` the rest. Off by default. The equalizer of Android is not used.
- `DsdExtractor`, `DsdDecimator`, `DsdExtractorsFactory`, `DsdUnsupportedException`: DSF and DFF.
- `VolumeBoost`: LoudnessEnhancer that survives being refused or killed by Android, which used to close the app when the output changed.
- `SoundFormatHandler`: the channel `com.renolation.music/sound_format`, for the format of a file and the equalizer bands.

To update, copy the new version over this folder and apply these changes again.
