import '../entities/batch_report.dart';
import '../entities/conversion_result.dart';
import '../entities/conversion_settings.dart';
import '../entities/source_photo.dart';
import '../output_name.dart';
import '../repositories/photo_converter.dart';

/// Converts photos one at a time, so only one decoded photo is in memory.
///
/// A photo that fails does not stop the batch, unless the reason would hit
/// every following photo too.
class ConvertBatch {
  const ConvertBatch(this._converter);

  final PhotoConverter _converter;

  /// [onResult] is awaited before the next photo starts, so what it stores
  /// is safe even if the app is closed right after. [firstNumber] is used in
  /// the new names when the original ones are not kept.
  Future<BatchReport> call(
    List<SourcePhoto> photos, {
    required ConversionSettings settings,
    int firstNumber = 1,
    void Function(SourcePhoto photo)? onStart,
    Future<void> Function(ConversionResult result)? onResult,
    bool Function()? shouldStop,
  }) async {
    final format = settings.format;
    final taken = {
      for (final name in await _converter.existingNames(settings.outputFolder))
        nameKey(name),
    };
    final results = <ConversionResult>[];
    var end = BatchEnd.finished;
    for (final (index, photo) in photos.indexed) {
      if (shouldStop?.call() ?? false) {
        end = BatchEnd.stopped;
        break;
      }
      onStart?.call(photo);
      final original = settings.keepName
          ? photo.name
          : 'Photo ${firstNumber + index}';
      final result = await _converter.convert(
        photo,
        outputName: uniqueName(outputName(original, format.extension), taken),
        settings: settings,
      );
      if (result is ConvertedPhoto) taken.add(nameKey(result.name));
      if (result is FailedPhoto && result.reason.stopsBatch) {
        // Nothing is wrong with this photo, so it stays with those to do.
        end = BatchEnd.storageFull;
        break;
      }
      results.add(result);
      await onResult?.call(result);
    }
    return BatchReport(
      format: format,
      results: results,
      notStarted: photos.sublist(results.length),
      end: end,
    );
  }
}
