import '../../library/domain/entities/media_key.dart';
import '../../sources/domain/entities/source_exception.dart';
import 'favourite_repository.dart';

/// Nút tim ở ngoài app: thông báo, màn hình khóa, widget. Ở đó không có chỗ báo
/// lỗi, nên server từ chối thì tim tự trở lại như cũ.
Future<void> toggleFavourite(
  FavouriteRepository favourites,
  MediaKey key,
) async {
  final keys = await favourites.watchKeys().first;
  try {
    await favourites.setFavourite(key, isFavourite: !keys.contains(key));
  } on SourceException {
    // Repository đã trả lại như cũ.
  }
}
