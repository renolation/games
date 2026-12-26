# Changes to audio_service 0.18.19

This is a copy of [audio_service 0.18.19](https://pub.dev/packages/audio_service/versions/0.18.19)
under its own licence (`LICENSE`), without `example/` and `test/`. The Dart and Apple code is
unchanged. Changes in existing files are marked `Renolation Music`:

- `AudioService.java`, `MediaButtonReceiver.java`: buttons made with `MediaControl.custom` also appear
  in the notification before Android 13. The original sends them only to the media session, which
  older systems do not show. `androidCompactActionIndices` counts them there.

To update, copy the new version over this folder and apply these changes again.
