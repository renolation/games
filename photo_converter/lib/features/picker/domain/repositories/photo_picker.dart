import '../../../conversion/domain/entities/source_photo.dart';
import '../entities/library_access.dart';

abstract interface class PhotoPicker {
  Future<LibraryAccess> access();

  /// Shows the system question. Also used to choose more photos when only
  /// some are allowed.
  Future<LibraryAccess> requestAccess();
  Future<void> openSystemSettings();

  /// Photos in the library that may be read, newest first.
  Future<List<SourcePhoto>> library();

  /// Opens a system screen. Null when the user cancels.
  Future<List<SourcePhoto>?> pick(PhotoSource source);
}
