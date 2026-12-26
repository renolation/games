import 'package:cloud_music/core/covers/cover_palette.dart';
import 'package:cloud_music/core/utils/format.dart';
import 'package:cloud_music/core/utils/text_normalizer.dart';
import 'package:cloud_music/features/downloads/domain/download_item.dart';
import 'package:cloud_music/features/downloads/domain/download_policy.dart';
import 'package:cloud_music/core/network/network_monitor.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  test('tìm kiếm bỏ dấu tiếng Việt và chữ hoa', () {
    expect(normalizeForSearch('  Mỹ  Tâm '), 'my tam');
    expect(normalizeForSearch('Đặng Thái Sơn'), 'dang thai son');
    expect(normalizeForSearch('Björk'), 'bjork');
    expect(normalizeForSearch('My\u0303'), 'my');
    expect(normalizeForSearch('椎名林檎'), '椎名林檎');
  });

  test('sắp xếp bỏ mạo từ ở đầu', () {
    expect(sortKeyOf('The Low Tides'), 'low tides');
    expect(sortKeyOf('A'), 'a');
    expect(sortKeyOf('The The'), 'the');
    expect(sortKeyOf('Theory'), 'theory');
  });

  test('định dạng thời gian và dung lượng', () {
    expect(formatDuration(const Duration(seconds: 65)), '1:05');
    expect(formatDuration(const Duration(hours: 1, seconds: 9)), '1:00:09');
    expect(formatLength(const Duration(minutes: 182)), '3 hr 2 min');
    expect(formatBytes(3200000000), '3.2 GB');
    expect(formatBytes(0), '0 MB');
    expect(
      formatDaysAgo(DateTime(2026, 1, 1, 23), DateTime(2026, 1, 2, 1)),
      'yesterday',
    );
  });

  test('chất lượng chỉ ghi những gì server trả về', () {
    expect(
      track('1', suffix: 'flac', bitDepth: 24, sampleRate: 96000).quality,
      'FLAC 24-bit / 96 kHz',
    );
    expect(
      track('1', suffix: 'flac', bitDepth: 16, sampleRate: 44100).quality,
      'FLAC 16-bit / 44.1 kHz',
    );
    expect(track('1', suffix: 'flac').quality, 'FLAC');
    expect(track('1').quality, isNull);
  });

  test('chữ trên gáy đĩa luôn đạt tương phản 4,5', () {
    for (var r = 0; r < 256; r += 51) {
      for (var g = 0; g < 256; g += 51) {
        for (var b = 0; b < 256; b += 51) {
          final palette = CoverPalette.fromPixels([
            for (var i = 0; i < 16; i++) ...[r, g, b, 255],
          ]);
          expect(
            CoverPalette.contrast(palette.background, palette.foreground),
            greaterThanOrEqualTo(4.5),
          );
          for (final (base, text) in [
            (0xFFF4F5F5, 0xFF565C59),
            (0xFF121413, 0xFFABB3AF),
          ]) {
            final tint = CoverPalette.readableTint(
              palette.background,
              base: base,
              text: text,
            );
            expect(
              CoverPalette.contrast(tint, text),
              greaterThanOrEqualTo(4.5),
            );
          }
        }
      }
    }
    expect(CoverPalette.fromPixels([]), CoverPalette.fallback);
  });

  test('điều kiện tải và kiểm tra đủ byte', () {
    expect(
      DownloadPolicy.holdFor(NetworkKind.mobile, wifiOnly: true),
      DownloadHold.waitingForWifi,
    );
    expect(
      DownloadPolicy.holdFor(NetworkKind.mobile, wifiOnly: false),
      DownloadHold.none,
    );
    expect(
      DownloadPolicy.holdFor(NetworkKind.none, wifiOnly: false),
      DownloadHold.waitingForNetwork,
    );
    bool isComplete(int received, int? announced, int? listed) =>
        DownloadPolicy.isComplete(
          received: received,
          announced: announced,
          listed: listed,
        );
    expect(isComplete(10, 10, 99), isTrue);
    expect(isComplete(9, 10, 9), isFalse);
    expect(isComplete(9, null, 10), isFalse);
    expect(isComplete(9, null, null), isTrue);
    expect(isComplete(0, null, null), isFalse);
  });
}
