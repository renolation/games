import 'photo_format.dart';

/// Short memory of the previous batch, shown on the first screen.
class LastBatch {
  const LastBatch({
    required this.count,
    required this.format,
    required this.finishedAt,
    required this.previewUris,
  });

  static const previewLimit = 6;

  final int count;
  final PhotoFormat format;
  final DateTime finishedAt;

  /// New files, at most [previewLimit].
  final List<String> previewUris;
}

abstract interface class LastBatchRepository {
  LastBatch? read();
  Future<void> write(LastBatch batch);
}
