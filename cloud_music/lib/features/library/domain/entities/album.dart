import '../../../../core/covers/cover_ref.dart';
import 'media_key.dart';

class Album {
  const Album({
    required this.key,
    required this.title,
    required this.artist,
    this.year,
    this.coverId,
    this.addedAt,
  });

  final MediaKey key;
  final String title;

  /// Ca sĩ của cả album, không phải của từng bài.
  final String artist;
  final int? year;
  final String? coverId;
  final DateTime? addedAt;

  CoverRef? get cover => CoverRef.of(key.accountId, coverId);

  @override
  bool operator ==(Object other) =>
      other is Album &&
      other.key == key &&
      other.title == title &&
      other.artist == artist &&
      other.year == year &&
      other.coverId == coverId &&
      other.addedAt == addedAt;

  @override
  int get hashCode => Object.hash(key, title, artist, year);
}
