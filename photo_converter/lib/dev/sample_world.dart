import '../features/conversion/domain/entities/photo_format.dart';
import '../features/conversion/domain/entities/source_photo.dart';
import '../features/limits/domain/services/rewarded_ads.dart';
import '../features/picker/domain/entities/library_access.dart';

/// Text shown while sample data is used. The check of the release build looks
/// for it, so it must not appear anywhere else.
const sampleBadge = 'SAMPLE DATA, NOT YOUR PHOTOS';

/// State of the pretended phone. Changed from the panel at the top.
class SampleWorld {
  int photoCount = 24;
  LibraryAccess access = LibraryAccess.notAsked;

  /// What the pretended system question is answered with.
  LibraryAccess answer = LibraryAccess.full;
  bool someFail = false;
  bool storageFull = false;
  bool backgroundAllowed = true;
  AdOutcome adOutcome = AdOutcome.rewarded;
  bool storeReachable = true;
  final trashed = <String>{};

  List<SourcePhoto> photos(PhotoFormat format, int count) {
    final now = DateTime.now();
    return [
      for (var i = 0; i < count; i++)
        SourcePhoto(
          uri: 'sample:${format.name}:$i',
          name: 'IMG_${2041 + i}.${format.extension.toUpperCase()}',
          format: format,
          fallbackDateMs: now
              .subtract(Duration(days: i ~/ 14, minutes: i))
              .millisecondsSinceEpoch,
          sizeBytes: 1500000 + (i * 7919) % 500000,
        ),
    ].where((p) => !trashed.contains(p.uri)).toList();
  }

  List<SourcePhoto> get library {
    final all = [
      ...photos(PhotoFormat.heic, photoCount),
      ...photos(PhotoFormat.jpg, 40),
      ...photos(PhotoFormat.png, 9),
      ...photos(PhotoFormat.tiff, 3),
      ...photos(PhotoFormat.gif, 1),
    ];
    return access == LibraryAccess.limited ? all.take(7).toList() : all;
  }
}
