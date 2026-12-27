import 'package:photo_converter/features/conversion/domain/entities/conversion_result.dart';
import 'package:photo_converter/features/conversion/domain/entities/conversion_settings.dart';
import 'package:photo_converter/features/conversion/domain/entities/photo_format.dart';
import 'package:photo_converter/features/conversion/domain/entities/source_photo.dart';
import 'package:photo_converter/features/conversion/domain/repositories/photo_converter.dart';

List<SourcePhoto> photos(int count, {PhotoFormat format = PhotoFormat.heic}) =>
    [
      for (var i = 1; i <= count; i++)
        SourcePhoto(
          uri: 'photo:$i',
          name: 'IMG_$i.${format.extension}',
          format: format,
          sizeBytes: 1000,
        ),
    ];

class FakeConverter implements PhotoConverter {
  FakeConverter({this.existing = const [], this.failures = const {}});

  final List<String> existing;

  /// Reason per original name.
  final Map<String, FailureReason> failures;
  final requested = <String>[];
  int cleanUps = 0;

  /// Runs while a photo is being converted.
  void Function(SourcePhoto photo)? during;

  @override
  Future<ConversionResult> convert(
    SourcePhoto photo, {
    required String outputName,
    required ConversionSettings settings,
  }) async {
    requested.add(outputName);
    during?.call(photo);
    final reason = failures[photo.name];
    if (reason != null) return FailedPhoto(photo, reason);
    return ConvertedPhoto(
      photo,
      uri: 'new:$outputName',
      name: outputName,
      sizeBytes: 2000,
      dateKept: true,
      locationKept: true,
    );
  }

  @override
  Future<List<String>> existingNames(SaveFolder folder) async => existing;

  @override
  Future<List<PhotoFormat>> writableFormats() async => PhotoFormat.outputs;

  @override
  Future<void> cleanUp() async => cleanUps++;
}
