import '../../../../core/covers/cover_ref.dart';

/// Gom từ album artist trong thư viện. Cùng tên trên hai server là một ca sĩ.
class Artist {
  const Artist({
    required this.name,
    required this.sortKey,
    required this.albumCount,
    required this.songCount,
    this.cover,
  });

  final String name;
  final String sortKey;
  final int albumCount;
  final int songCount;
  final CoverRef? cover;
}
