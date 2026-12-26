# Changes to just_audio 0.10.6

This is a copy of [just_audio 0.10.6](https://pub.dev/packages/just_audio/versions/0.10.6) under its
own licence (`LICENSE`), without `example/` and `test/`. The Dart and Apple code is unchanged.
Changes in existing files are marked `Renolation Music`:

- `android/build.gradle.kts`: Media3 1.6.1 instead of 1.4.1, minSdk 21, JUnit for the tests.
- `AudioPlayer.java`: uses the two factories below, and reports unsupported DSD with its own code. `AudioPlayer.java` and `MainMethodCallHandler.java`: all use of `AudioEffect` is removed, so an `AudioPipeline` with Android effects does nothing. Boosting with LoudnessEnhancer closed the app on a HiBy R4 when the output changed, and silenced its direct outputs.
- `JustAudioPlugin.java`: registers `SoundFormatHandler`.

New files, all in `android/src/main/java/com/ryanheise/just_audio/`:

- `HighResolutionOutput`, `PcmConversion`: 24-bit output.
- `ParametricEqualizer`, `EqualizerProcessor`: bell and shelf filters. The processor handles 16-bit output, `HighResolutionOutput` the rest. Off by default. The equalizer of Android is not used.
- `DsdExtractor`, `DsdDecimator`, `DsdExtractorsFactory`, `DsdUnsupportedException`: DSF and DFF.
- `Limiter`: volume boost without clipping, run by `ParametricEqualizer`.
- `SoundFormatHandler`: the channel `com.renolation.music/sound_format`, for the format of a file the equalizer bands and the volume boost.

To update, copy the new version over this folder and apply these changes again.
