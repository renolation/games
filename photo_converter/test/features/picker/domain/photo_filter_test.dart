import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/features/conversion/domain/entities/photo_format.dart';
import 'package:photo_converter/features/conversion/domain/entities/source_photo.dart';
import 'package:photo_converter/features/picker/domain/photo_filter.dart';

import '../../../support/fakes.dart';

void main() {
  test('HEIC comes first, then the most common format', () {
    final all = [
      ...photos(2, format: PhotoFormat.png),
      ...photos(9),
      ...photos(30, format: PhotoFormat.jpg),
      const SourcePhoto(uri: 'raw', name: 'a.dng'),
    ];
    expect(countByFormat(all), [
      (PhotoFormat.heic, 9),
      (PhotoFormat.jpg, 30),
      (PhotoFormat.png, 2),
    ]);
  });

  test('photos are split by local day and undated ones come last', () {
    SourcePhoto at(String uri, DateTime? d) => SourcePhoto(
      uri: uri,
      name: uri,
      fallbackDateMs: d?.millisecondsSinceEpoch,
    );
    final days = groupByDay([
      at('a', DateTime(2026, 12, 12, 23, 59)),
      at('x', null),
      at('b', DateTime(2026, 12, 12, 0, 1)),
      at('c', DateTime(2026, 12, 11, 23, 59)),
    ]);
    expect(days.map((d) => d.$1), [
      DateTime(2026, 12, 12),
      DateTime(2026, 12, 11),
      null,
    ]);
    expect(days.first.$2.map((p) => p.uri), ['a', 'b']);
  });
}
