import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/features/conversion/domain/entities/batch_report.dart';
import 'package:photo_converter/features/conversion/domain/entities/conversion_result.dart';
import 'package:photo_converter/features/conversion/domain/entities/conversion_settings.dart';
import 'package:photo_converter/features/conversion/domain/entities/photo_format.dart';
import 'package:photo_converter/features/conversion/domain/entities/source_photo.dart';
import 'package:photo_converter/features/conversion/domain/usecases/convert_batch.dart';

import '../../../support/fakes.dart';

void main() {
  const settings = ConversionSettings();

  test('a broken photo is reported and the rest go on', () async {
    final converter = FakeConverter(
      failures: {'IMG_2.heic': FailureReason.damaged},
    );
    final report = await ConvertBatch(converter)(photos(4), settings: settings);
    expect(report.converted, hasLength(3));
    expect(report.failed.single.reason, FailureReason.damaged);
    expect(report.end, BatchEnd.finished);
    expect(report.bytesBefore, 3000);
    expect(report.bytesAfter, 6000);
    expect(report.sourceFormat, PhotoFormat.heic);
  });

  test('equal names in one batch and in the folder get numbers', () async {
    final converter = FakeConverter(existing: ['img_1.JPG']);
    const twins = [
      SourcePhoto(uri: 'a', name: 'IMG_1.HEIC'),
      SourcePhoto(uri: 'b', name: 'IMG_1.png'),
    ];
    await ConvertBatch(converter)(twins, settings: settings);
    expect(converter.requested, ['IMG_1 (1).jpg', 'IMG_1 (2).jpg']);
  });

  test('a failed photo does not use up its name', () async {
    final converter = FakeConverter(
      failures: {'a.heic': FailureReason.damaged},
    );
    const twins = [
      SourcePhoto(uri: 'a', name: 'a.heic'),
      SourcePhoto(uri: 'b', name: 'a.png'),
    ];
    await ConvertBatch(converter)(twins, settings: settings);
    expect(converter.requested, ['a.jpg', 'a.jpg']);
  });

  test('names are numbered when the original name is not wanted', () async {
    final converter = FakeConverter(existing: ['Photo 2.webp']);
    await ConvertBatch(converter)(
      photos(3),
      settings: const ConversionSettings(
        format: PhotoFormat.webp,
        keepName: false,
      ),
    );
    expect(converter.requested, [
      'Photo 1.webp',
      'Photo 2 (1).webp',
      'Photo 3.webp',
    ]);
  });

  test('stop keeps finished photos and lists the ones not started', () async {
    var stop = false;
    final converter = FakeConverter()
      ..during = (photo) => stop = photo.uri == 'photo:2';
    final report = await ConvertBatch(converter)(
      photos(5),
      settings: settings,
      shouldStop: () => stop,
    );
    expect(report.converted, hasLength(2));
    expect(report.notStarted, hasLength(3));
    expect(report.end, BatchEnd.stopped);
  });

  test('a stop during the last photo is a finished batch', () async {
    var stop = false;
    final converter = FakeConverter()..during = (_) => stop = true;
    final report = await ConvertBatch(converter)(
      photos(1),
      settings: settings,
      shouldStop: () => stop,
    );
    expect(report.end, BatchEnd.finished);
  });

  test('full storage ends the batch at once', () async {
    final converter = FakeConverter(
      failures: {'IMG_3.heic': FailureReason.storageFull},
    );
    final report = await ConvertBatch(converter)(photos(9), settings: settings);
    expect(converter.requested, hasLength(3));
    expect(report.end, BatchEnd.storageFull);
    expect(report.converted, hasLength(2));
    expect(report.failed, isEmpty);
    expect(report.notStarted, hasLength(7));
    expect(report.total, 9);
  });

  test('each result is stored before the next photo starts', () async {
    final log = <String>[];
    final converter = FakeConverter()..during = (p) => log.add('do ${p.uri}');
    await ConvertBatch(converter)(
      photos(2),
      settings: settings,
      onResult: (r) async {
        await Future<void>.delayed(Duration.zero);
        log.add('stored ${r.photo.uri}');
      },
    );
    expect(log, [
      'do photo:1',
      'stored photo:1',
      'do photo:2',
      'stored photo:2',
    ]);
  });

  test('a successful second try replaces the failure', () async {
    final converter = FakeConverter(
      failures: {'IMG_1.heic': FailureReason.notOnPhone},
    );
    final report = await ConvertBatch(converter)(photos(2), settings: settings);
    final again = ConvertedPhoto(
      report.failed.single.photo,
      uri: 'new',
      name: 'IMG_1.jpg',
      sizeBytes: 1,
    );
    final updated = report.replacing(again);
    expect(updated.failed, isEmpty);
    expect(updated.converted, hasLength(2));
  });

  test('ultra copies only when nothing has to change', () {
    const ultra = ConversionSettings(quality: PhotoQuality.ultra);
    expect(ultra.copiesUnchanged(PhotoFormat.jpg), isTrue);
    expect(ultra.copiesUnchanged(PhotoFormat.heic), isFalse);
    expect(
      ultra.copyWith(keepLocation: false).copiesUnchanged(PhotoFormat.jpg),
      isFalse,
    );
    expect(settings.copiesUnchanged(PhotoFormat.jpg), isFalse);
  });
}
