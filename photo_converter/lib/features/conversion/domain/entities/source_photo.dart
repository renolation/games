import 'photo_format.dart';

/// The ways a user can bring photos into the app.
enum PhotoSource { library, folder, files, picker }

/// A photo the user chose, as described by the system that provided it.
class SourcePhoto {
  const SourcePhoto({
    required this.uri,
    required this.name,
    this.format,
    this.fallbackDateMs,
    this.sizeBytes = 0,
    this.nameHidden = false,
  });

  final String uri;
  final String name;

  /// Format according to the system, null when it is not a known one.
  final PhotoFormat? format;

  /// Date the system keeps for the photo, used when its EXIF has none.
  final int? fallbackDateMs;
  final int sizeBytes;

  /// Android gave a number in place of the real name, as its photo picker does.
  final bool nameHidden;

  @override
  bool operator ==(Object other) => other is SourcePhoto && other.uri == uri;

  @override
  int get hashCode => uri.hashCode;
}
