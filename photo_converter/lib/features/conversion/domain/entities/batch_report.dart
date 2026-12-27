import 'conversion_result.dart';
import 'photo_format.dart';
import 'source_photo.dart';

enum BatchEnd { finished, stopped, storageFull }

/// Outcome of a batch: every photo is converted, failed or not started.
class BatchReport {
  const BatchReport({
    required this.format,
    required this.results,
    this.notStarted = const [],
    this.end = BatchEnd.finished,
  });

  final PhotoFormat format;
  final List<ConversionResult> results;
  final List<SourcePhoto> notStarted;
  final BatchEnd end;

  List<ConvertedPhoto> get converted => [...results.whereType()];
  List<FailedPhoto> get failed => [...results.whereType()];

  int get total => results.length + notStarted.length;
  int get bytesBefore => converted.fold(0, (sum, r) => sum + r.photo.sizeBytes);
  int get bytesAfter => converted.fold(0, (sum, r) => sum + r.sizeBytes);

  /// Format shared by all converted originals, or null when they differ.
  PhotoFormat? get sourceFormat {
    final formats = {for (final r in converted) r.photo.format};
    return formats.length == 1 ? formats.single : null;
  }

  /// This report with the outcome of a second try put in its place.
  BatchReport replacing(ConversionResult retried) => BatchReport(
    format: format,
    results: [for (final r in results) r.photo == retried.photo ? retried : r],
    notStarted: notStarted,
    end: end,
  );
}
