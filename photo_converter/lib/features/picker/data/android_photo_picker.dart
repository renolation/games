import '../../../core/platform/photo_channel.dart';
import '../../conversion/domain/entities/photo_format.dart';
import '../../conversion/domain/entities/source_photo.dart';
import '../domain/entities/library_access.dart';
import '../domain/repositories/photo_picker.dart';

class AndroidPhotoPicker implements PhotoPicker {
  const AndroidPhotoPicker(this._channel);

  final PhotoChannel _channel;

  @override
  Future<LibraryAccess> access() => _access('access');

  @override
  Future<LibraryAccess> requestAccess() => _access('requestAccess');

  Future<LibraryAccess> _access(String method) async =>
      LibraryAccess.values.asNameMap()[await _channel.call<String>(method)] ??
      LibraryAccess.denied;

  @override
  Future<void> openSystemSettings() => _channel.call<void>('openSettings');

  @override
  Future<List<SourcePhoto>> library() async => _photos(
    await _channel.rowsOrNull('library') ?? const [],
    onlyKnown: true,
  );

  @override
  Future<List<SourcePhoto>?> pick(PhotoSource source) async {
    final rows = await _channel.rowsOrNull('pick', {'source': source.name});
    if (rows == null) return null;
    // A folder holds other files too. What the user pointed at one by one is
    // always taken, and reported when it cannot be read.
    return _photos(
      rows,
      onlyKnown: source == PhotoSource.folder,
      fromPicker: source == PhotoSource.picker,
    );
  }

  static List<SourcePhoto> _photos(
    List<Map<String, Object?>> rows, {
    required bool onlyKnown,
    bool fromPicker = false,
  }) {
    final photos = <SourcePhoto>[];
    for (final row in rows) {
      final name = row['name']! as String;
      final format = PhotoFormat.guess(
        mimeType: row['mimeType'] as String?,
        name: name,
      );
      if (format == null && onlyKnown) continue;
      photos.add(
        SourcePhoto(
          uri: row['uri']! as String,
          name: name,
          format: format,
          fallbackDateMs: row['dateMs'] as int?,
          sizeBytes: row['sizeBytes'] as int? ?? 0,
          nameHidden: fromPicker && _isNumberOf(row['uri']! as String, name),
        ),
      );
    }
    return photos;
  }

  /// `content://media/picker/0/…/media/148` comes with the name `148.heic`.
  static bool _isNumberOf(String uri, String name) {
    final id = Uri.parse(uri).pathSegments.lastOrNull;
    return id != null && (name == id || name.startsWith('$id.'));
  }
}
