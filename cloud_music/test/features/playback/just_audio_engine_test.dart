import 'package:cloud_music/features/playback/data/just_audio_engine.dart';
import 'package:cloud_music/features/playback/domain/audio_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';

void main() {
  bool? isPrecise(Uri uri) => (audioSourceOf(uri) as ProgressiveAudioSource)
      .options
      ?.darwinAssetOptions
      ?.preferPreciseDurationAndTiming;

  test('bài đã tải thì iOS tua theo thời gian chính xác', () {
    expect(isPrecise(Uri.file('/music/1.flac')), isTrue);
  });

  test('bài trên mạng thì tua ngay, không chờ tải hết phần trước', () {
    expect(
      isPrecise(Uri.parse('https://music.example/rest/stream.view?id=1')),
      isFalse,
    );
  });

  group('vị trí đang phát', () {
    final start = DateTime(2026);

    Duration position(Duration? duration, {bool isPlaying = true}) =>
        positionOf(
          PlaybackEvent(
            processingState: ProcessingState.ready,
            updateTime: start,
            updatePosition: const Duration(seconds: 10),
            duration: duration,
          ),
          isPlaying: isPlaying,
          speed: 1.5,
          now: start.add(const Duration(seconds: 20)),
        );

    test('bản chuyển mã báo độ dài 0 thì vị trí vẫn chạy', () {
      expect(position(Duration.zero), const Duration(seconds: 40));
      expect(knownDuration(Duration.zero), isNull);
    });

    test('biết độ dài thì không chạy quá cuối bài', () {
      expect(
        position(const Duration(seconds: 30)),
        const Duration(seconds: 30),
      );
      expect(position(const Duration(minutes: 3)), const Duration(seconds: 40));
    });

    test('đang dừng thì đứng yên', () {
      expect(
        position(const Duration(minutes: 3), isPlaying: false),
        const Duration(seconds: 10),
      );
    });
  });

  test('mã lỗi đường truyền của iOS tách khỏi lỗi giải mã', () {
    expect(failureOf(-1009), EngineFailure.network);
    expect(failureOf(-1005), EngineFailure.network);
    expect(failureOf(-1001), EngineFailure.network);
    // AVFoundation không đọc được định dạng, và lỗi nguồn chung của Android.
    expect(failureOf(-11828), EngineFailure.other);
    expect(failureOf(0), EngineFailure.other);
    expect(failureOf(null), EngineFailure.other);
  });
}
