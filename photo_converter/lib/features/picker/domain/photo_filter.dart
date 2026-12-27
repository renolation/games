import '../../conversion/domain/entities/photo_format.dart';
import '../../conversion/domain/entities/source_photo.dart';

/// Number of photos per format, most useful first: formats that need
/// converting come before JPG, then by count.
List<(PhotoFormat, int)> countByFormat(Iterable<SourcePhoto> photos) {
  final counts = <PhotoFormat, int>{};
  for (final p in photos) {
    final format = p.format;
    if (format != null) counts[format] = (counts[format] ?? 0) + 1;
  }
  int rank(PhotoFormat f) => f == PhotoFormat.heic ? 0 : 1;
  final rows = [for (final e in counts.entries) (e.key, e.value)];
  return rows..sort((a, b) {
    final byRank = rank(a.$1).compareTo(rank(b.$1));
    return byRank != 0 ? byRank : b.$2.compareTo(a.$2);
  });
}

/// Splits photos, given newest first, into days. Photos without a date come
/// last under null.
List<(DateTime?, List<SourcePhoto>)> groupByDay(Iterable<SourcePhoto> photos) {
  final days = <DateTime?, List<SourcePhoto>>{};
  final undated = <SourcePhoto>[];
  for (final p in photos) {
    final ms = p.fallbackDateMs;
    if (ms == null) {
      undated.add(p);
      continue;
    }
    final at = DateTime.fromMillisecondsSinceEpoch(ms);
    days.putIfAbsent(DateTime(at.year, at.month, at.day), () => []).add(p);
  }
  return [
    for (final e in days.entries) (e.key, e.value),
    if (undated.isNotEmpty) (null, undated),
  ];
}
