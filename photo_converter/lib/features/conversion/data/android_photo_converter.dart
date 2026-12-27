import 'dart:io';
import 'dart:isolate';

import 'package:flutter/services.dart';

import '../../../core/platform/photo_channel.dart';
import '../domain/entities/conversion_result.dart';
import '../domain/entities/conversion_settings.dart';
import '../domain/entities/photo_format.dart';
import '../domain/entities/source_photo.dart';
import '../domain/repositories/photo_converter.dart';
import '../domain/sniff_format.dart';
import 'codecs/dart_codec.dart';
import 'codecs/raw_photo.dart';

/// Decoded pixels in a cache file, so that they are not copied through the
/// platform channel.
typedef _RawFile = ({
  String path,
  int width,
  int height,
  Map<String, Object?> metadata,
  bool animated,
  bool hadLocation,
});

/// Joins the codecs of the phone, behind the channel, with those in Dart.
class AndroidPhotoConverter implements PhotoConverter {
  const AndroidPhotoConverter(this._channel);

  final PhotoChannel _channel;

  @override
  Future<List<PhotoFormat>> writableFormats() async {
    final heic = await _channel.call<bool>('canWriteHeic') ?? false;
    return [
      for (final f in PhotoFormat.outputs)
        if (f != PhotoFormat.heic || heic) f,
    ];
  }

  @override
  Future<List<String>> existingNames(SaveFolder folder) async {
    try {
      return await _channel.strings('existingNames', {
        'folder': folder.uri,
        'folderPath': folder.label,
      });
    } on PlatformException {
      // The folder is gone. Saving says so for each photo, and never
      // overwrites a file whose name was not known here.
      return const [];
    }
  }

  @override
  Future<void> cleanUp() => _channel.call<void>('cleanUp');

  @override
  Future<ConversionResult> convert(
    SourcePhoto photo, {
    required String outputName,
    required ConversionSettings settings,
  }) async {
    final scratch = <String>[];
    try {
      return await _convert(photo, outputName, settings, scratch);
    } on PlatformException catch (e) {
      final reason =
          FailureReason.values.asNameMap()[e.code] ?? FailureReason.unknown;
      return FailedPhoto(photo, reason, '${e.message}');
    } on PhotoTooLarge catch (e) {
      return FailedPhoto(photo, FailureReason.tooLarge, '$e');
    } on UnsupportedVariant catch (e) {
      return FailedPhoto(photo, FailureReason.unsupported, '$e');
    } on UnreadablePhoto catch (e) {
      return FailedPhoto(photo, FailureReason.damaged, '$e');
    } on FileSystemException catch (e) {
      final full = e.osError?.errorCode == _noSpaceLeft;
      return FailedPhoto(
        photo,
        full ? FailureReason.storageFull : FailureReason.unknown,
        '$e',
      );
    } on Exception catch (e) {
      return FailedPhoto(photo, FailureReason.unknown, '$e');
    } finally {
      for (final path in scratch) {
        final file = File(path);
        if (file.existsSync()) file.deleteSync();
      }
    }
  }

  static const _noSpaceLeft = 28;

  Future<ConversionResult> _convert(
    SourcePhoto photo,
    String outputName,
    ConversionSettings settings,
    List<String> scratch,
  ) async {
    final seen = (await _channel.map('inspect', {'uri': photo.uri}))!;
    final source = sniffFormat(seen['head']! as Uint8List, name: photo.name);
    if (source == null) {
      return FailedPhoto(photo, FailureReason.unsupported);
    }
    final maxPixels = seen['maxPixels']! as int;
    final target = settings.format;
    final keep = {
      'keepDate': settings.keepDate,
      'keepLocation': settings.keepLocation,
      'fallbackDateMs': photo.fallbackDateMs,
    };
    final arguments = {
      'uri': photo.uri,
      'format': target.name,
      'mimeType': target.mimeType,
      'outputName': outputName,
      'quality': settings.quality.value,
      'folder': settings.outputFolder.uri,
      'folderPath': settings.outputFolder.label,
      ...keep,
    };

    if (settings.copiesUnchanged(source)) {
      final copied = await _channel.map('copyUnchanged', arguments);
      if (copied != null) return _success(photo, copied);
    }

    _RawFile? raw;
    if (source.reader == Codec.dart) {
      final path = (await _channel.call<String>('cacheSource', {
        'uri': photo.uri,
      }))!;
      scratch
        ..add(path)
        ..add('$path.rgba');
      raw = await Isolate.run(() => _decodeFile(path, source, maxPixels));
    }

    if (target.writer == Codec.system) {
      final row = await _channel.map('convert', {
        ...arguments,
        if (raw != null)
          'raw': {
            'path': raw.path,
            'width': raw.width,
            'height': raw.height,
            'metadata': raw.metadata,
          },
      });
      return _success(photo, row!, animated: raw?.animated ?? false);
    }

    if (raw == null) {
      final row = (await _channel.map('decodeRaw', {
        'uri': photo.uri,
        ...keep,
      }))!;
      raw = (
        path: row['path']! as String,
        width: row['width']! as int,
        height: row['height']! as int,
        metadata: (row['metadata']! as Map<Object?, Object?>).cast(),
        animated: row['animated']! as bool,
        hadLocation: row['hadLocation']! as bool,
      );
      scratch.add(raw.path);
    } else {
      raw = _withRules(raw, photo, settings);
    }
    final pixels = raw;
    final output = '${pixels.path}.${target.extension}';
    scratch.add(output);
    await Isolate.run(() => _encodeFile(pixels, target, output));
    final row = (await _channel.map('publish', {
      ...arguments,
      'path': output,
    }))!;
    final kept = PhotoMetadata.fromMap(pixels.metadata);
    return _success(photo, {
      ...row,
      'dateKept': target.keepsMetadata && kept.dateTimeOriginal != null,
      'locationKept':
          !pixels.hadLocation || target.keepsMetadata && kept.hasLocation,
    }, animated: pixels.animated);
  }

  /// Applies for a photo that never went through Kotlin what Kotlin does for
  /// the others.
  static _RawFile _withRules(
    _RawFile raw,
    SourcePhoto photo,
    ConversionSettings settings,
  ) {
    final m = PhotoMetadata.fromMap(raw.metadata);
    final fallback = photo.fallbackDateMs;
    final missing = m.dateTimeOriginal == null && fallback != null;
    final (date, offset) = !settings.keepDate
        ? (null, null)
        : missing
        ? exifDate(DateTime.fromMillisecondsSinceEpoch(fallback))
        : (m.dateTimeOriginal, m.offsetTimeOriginal);
    final place = settings.keepLocation;
    return (
      path: raw.path,
      width: raw.width,
      height: raw.height,
      animated: raw.animated,
      hadLocation: raw.hadLocation,
      metadata: PhotoMetadata(
        dateTimeOriginal: date,
        offsetTimeOriginal: offset,
        latitude: place ? m.latitude : null,
        longitude: place ? m.longitude : null,
        altitude: place ? m.altitude : null,
        make: m.make,
        model: m.model,
      ).toMap(),
    );
  }

  static ConvertedPhoto _success(
    SourcePhoto photo,
    Map<String, Object?> row, {
    bool animated = false,
  }) => ConvertedPhoto(
    photo,
    uri: row['uri']! as String,
    name: row['name']! as String,
    sizeBytes: row['sizeBytes']! as int,
    dateKept: row['dateKept'] as bool? ?? false,
    locationKept: row['locationKept'] as bool? ?? false,
    firstFrameOnly: animated || (row['animated'] as bool? ?? false),
  );
}

/// EXIF form of a date, and its offset from UTC.
(String, String) exifDate(DateTime date) {
  String two(int v) => '$v'.padLeft(2, '0');
  final d = date.toLocal();
  final offset = d.timeZoneOffset.inMinutes;
  return (
    '${'${d.year}'.padLeft(4, '0')}:${two(d.month)}:${two(d.day)} '
        '${two(d.hour)}:${two(d.minute)}:${two(d.second)}',
    '${offset < 0 ? '-' : '+'}${two(offset.abs() ~/ 60)}:'
        '${two(offset.abs() % 60)}',
  );
}

_RawFile _decodeFile(String path, PhotoFormat format, int maxPixels) {
  final decoded = decodeWithDart(
    File(path).readAsBytesSync(),
    format,
    maxPixels: maxPixels,
  );
  final output = '$path.rgba';
  File(output).writeAsBytesSync(decoded.photo.rgba);
  return (
    path: output,
    width: decoded.photo.width,
    height: decoded.photo.height,
    metadata: decoded.metadata.toMap(),
    animated: decoded.moreFrames,
    hadLocation: decoded.metadata.hasLocation,
  );
}

void _encodeFile(_RawFile raw, PhotoFormat format, String output) {
  final photo = RawPhoto(
    width: raw.width,
    height: raw.height,
    rgba: File(raw.path).readAsBytesSync(),
  );
  final metadata = PhotoMetadata.fromMap(raw.metadata);
  File(output)
      .writeAsBytesSync(encodeWithDart(photo, format, metadata), flush: true);
}
