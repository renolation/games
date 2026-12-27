import '../entities/conversion_result.dart';
import '../entities/conversion_settings.dart';
import '../entities/photo_format.dart';
import '../entities/source_photo.dart';

abstract interface class PhotoConverter {
  /// Formats this phone can really write, in display order.
  Future<List<PhotoFormat>> writableFormats();

  /// Names already used in [folder], as far as the app may see them.
  Future<List<String>> existingNames(SaveFolder folder);

  /// Never throws for a photo that cannot be converted: the reason is returned.
  /// A failed photo leaves no file behind, and the original is never changed.
  Future<ConversionResult> convert(
    SourcePhoto photo, {
    required String outputName,
    required ConversionSettings settings,
  });

  /// Removes unfinished files left when the app was closed during a batch.
  Future<void> cleanUp();
}

/// Lets a batch go on while another app is in front.
abstract interface class BackgroundWork {
  /// Returns false when the system does not allow it. The batch still runs.
  Future<bool> start({required int total});
  Future<void> progress(int done, int total);
  Future<void> stop();

  /// Fires when the user or the system asks the batch to stop.
  Stream<void> get stopRequests;
}

/// What can be done with files after a batch.
abstract interface class OutputActions {
  Future<bool> share(List<String> uris, String mimeType);

  /// Opens the folder, or the photo when the phone cannot show folders.
  Future<bool> openFolder(SaveFolder folder, {String? photoUri});

  /// Null when the user cancels.
  Future<SaveFolder?> chooseFolder();
}
