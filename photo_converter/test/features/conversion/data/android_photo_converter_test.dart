import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/core/platform/photo_channel.dart';
import 'package:photo_converter/features/conversion/data/android_photo_converter.dart';
import 'package:photo_converter/features/conversion/domain/entities/conversion_result.dart';
import 'package:photo_converter/features/conversion/domain/entities/conversion_settings.dart';
import 'package:photo_converter/features/conversion/domain/entities/photo_format.dart';
import 'package:photo_converter/features/conversion/domain/entities/source_photo.dart';

/// Stands in for the Kotlin side, with real files in a scratch folder.
class _Phone {
  _Phone(this.original, this.scratch);

  final Uint8List original;
  final Directory scratch;
  final calls = <String, Map<Object?, Object?>>{};
  String? failAt;
  String failure = 'damaged';
  int maxPixels = 50000000;
  Uint8List? published;
  bool canCopy = true;

  static const _saved = {
    'uri': 'new',
    'name': 'a.x',
    'sizeBytes': 5,
    'dateKept': true,
    'locationKept': true,
    'animated': false,
  };

  Future<Object?> answer(MethodCall call) async {
    final arguments = (call.arguments as Map<Object?, Object?>?) ?? {};
    calls[call.method] = arguments;
    if (call.method == failAt) throw PlatformException(code: failure);
    switch (call.method) {
      case 'inspect':
        return {
          'head': original.sublist(0, original.length.clamp(0, 64)),
          'maxPixels': maxPixels,
        };
      case 'cacheSource':
        final file = File('${scratch.path}/source')..writeAsBytesSync(original);
        return file.path;
      case 'decodeRaw':
        final file = File('${scratch.path}/raw')
          ..writeAsBytesSync(Uint8List(4 * 3 * 4)..fillRange(0, 48, 255));
        return {
          'path': file.path,
          'width': 4,
          'height': 3,
          'animated': true,
          'hadDate': true,
          'hadLocation': false,
          'metadata': {'dateTimeOriginal': '2024:05:06 07:08:09'},
        };
      case 'publish':
        published = File(arguments['path']! as String).readAsBytesSync();
        return {'uri': 'new', 'name': 'a.x', 'sizeBytes': published!.length};
      case 'copyUnchanged':
        return canCopy ? _saved : null;
      case 'convert':
        return _saved;
    }
    return null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('photo_converter/photos');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory scratch;

  setUp(() => scratch = Directory.systemTemp.createTempSync('converter'));
  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    scratch.deleteSync(recursive: true);
  });

  final jpg = Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, ...Uint8List(60)]);
  // 2 x 1 pixels, binary PPM.
  final ppm = Uint8List.fromList([
    ...'P6\n2 1\n255\n'.codeUnits,
    ...[255, 0, 0, 0, 0, 255],
  ]);

  _Phone phone(Uint8List original) {
    final phone = _Phone(original, scratch);
    messenger.setMockMethodCallHandler(channel, phone.answer);
    return phone;
  }

  Future<ConversionResult> convert(
    ConversionSettings settings, {
    String name = 'a.jpg',
  }) => AndroidPhotoConverter(PhotoChannel()).convert(
    SourcePhoto(uri: 'old', name: name, fallbackDateMs: 86400000),
    outputName: 'a.x',
    settings: settings,
  );

  void expectNoLeftovers() => expect(scratch.listSync(), isEmpty);

  test('leaves a common photo to the phone', () async {
    final p = phone(jpg);
    final result = await convert(
      const ConversionSettings(format: PhotoFormat.webp),
    );
    expect(result, isA<ConvertedPhoto>());
    expect(p.calls.keys, ['inspect', 'convert']);
    expect(p.calls['convert'], containsPair('quality', 92));
    expect(p.calls['convert'], containsPair('format', 'webp'));
    expect(p.calls['convert']!.containsKey('raw'), isFalse);
  });

  test('copies an ultra photo, or converts it when that fails', () async {
    const ultra = ConversionSettings(quality: PhotoQuality.ultra);
    final p = phone(jpg);
    await convert(ultra);
    expect(p.calls.keys, ['inspect', 'copyUnchanged']);
    final q = phone(jpg)..canCopy = false;
    await convert(ultra);
    expect(q.calls.keys, ['inspect', 'copyUnchanged', 'convert']);
  });

  test('decodes in Dart what the phone cannot read', () async {
    final p = phone(ppm);
    final result = await convert(const ConversionSettings(), name: 'a.ppm');
    expect(result, isA<ConvertedPhoto>());
    final raw = p.calls['convert']!['raw']! as Map<Object?, Object?>;
    expect((raw['width'], raw['height']), (2, 1));
    expectNoLeftovers();
  });

  test('encodes in Dart what the phone cannot write', () async {
    final p = phone(jpg);
    final result = await convert(
      const ConversionSettings(format: PhotoFormat.tiff),
    ) as ConvertedPhoto;
    expect(p.calls.keys, ['inspect', 'decodeRaw', 'publish']);
    expect(p.published!.sublist(0, 4), [0x49, 0x49, 42, 0]);
    expect(result.dateKept, isTrue);
    expect(result.firstFrameOnly, isTrue);
    expectNoLeftovers();
  });

  test('passes on the file and, apart from it, the folder', () async {
    for (final (format, folder) in [
      (PhotoFormat.tiff, 'Pictures/Converted'),
      (PhotoFormat.tga, 'Download/Converted'),
    ]) {
      final p = phone(jpg);
      await convert(ConversionSettings(format: format));
      expect(p.calls['publish'], containsPair('folderPath', folder));
      expect(p.calls['publish']!['path'], startsWith(scratch.path));
    }
  });

  test('says that a format without EXIF loses the date', () async {
    phone(jpg);
    final result = await convert(
      const ConversionSettings(format: PhotoFormat.bmp),
    ) as ConvertedPhoto;
    expect(result.dateKept, isFalse);
    expect(result.locationKept, isTrue);
  });

  test('uses the file date only when dates are kept', () async {
    phone(ppm);
    const tiff = ConversionSettings(format: PhotoFormat.tiff);
    final kept = await convert(tiff, name: 'a.ppm') as ConvertedPhoto;
    expect(kept.dateKept, isTrue);
    final removed = await convert(
      tiff.copyWith(keepDate: false),
      name: 'a.ppm',
    ) as ConvertedPhoto;
    expect(removed.dateKept, isFalse);
    expectNoLeftovers();
  });

  test('gives the reason of the phone, and leaves no files', () async {
    for (final (step, code) in [
      ('inspect', 'notOnPhone'),
      ('cacheSource', 'noAccess'),
      ('convert', 'storageFull'),
    ]) {
      final p = phone(ppm)
        ..failAt = step
        ..failure = code;
      final result = await convert(const ConversionSettings(), name: 'a.ppm');
      expect((result as FailedPhoto).reason.name, code, reason: step);
      expect(p.published, isNull);
      expectNoLeftovers();
    }
  });

  test('refuses what is damaged, unknown or too large', () async {
    Future<FailureReason> reasonOf(Uint8List bytes, {int? maxPixels}) async {
      final p = phone(bytes);
      if (maxPixels != null) p.maxPixels = maxPixels;
      final result = await convert(const ConversionSettings(), name: 'a.ppm');
      expectNoLeftovers();
      return (result as FailedPhoto).reason;
    }

    expect(
      await reasonOf(Uint8List.fromList(List.filled(80, 7))),
      FailureReason.unsupported,
    );
    expect(await reasonOf(ppm.sublist(0, 12)), FailureReason.damaged);
    expect(await reasonOf(ppm, maxPixels: 1), FailureReason.tooLarge);
  });

  test('offers HEIC only on phones that can write it', () async {
    for (final can in [true, false]) {
      messenger.setMockMethodCallHandler(channel, (_) async => can);
      final formats = await AndroidPhotoConverter(PhotoChannel())
          .writableFormats();
      expect(formats.contains(PhotoFormat.heic), can);
      expect(formats, contains(PhotoFormat.tga));
    }
  });
}
