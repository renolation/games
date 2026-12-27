import 'source_photo.dart';

/// Why a photo was not converted.
enum FailureReason {
  damaged,
  unsupported,
  tooLarge,
  storageFull,
  notOnPhone,
  noAccess,
  notSaved,
  unknown;

  /// Whether trying the same photo again may work.
  bool get canRetry => switch (this) {
    damaged || unsupported || tooLarge => false,
    _ => true,
  };

  /// Whether every following photo would fail in the same way.
  bool get stopsBatch => this == storageFull;
}

/// What happened to one photo of a batch.
sealed class ConversionResult {
  const ConversionResult(this.photo);

  final SourcePhoto photo;
}

class ConvertedPhoto extends ConversionResult {
  const ConvertedPhoto(
    super.photo, {
    required this.uri,
    required this.name,
    required this.sizeBytes,
    this.dateKept = false,
    this.locationKept = false,
    this.firstFrameOnly = false,
  });

  /// Address of the new file.
  final String uri;
  final String name;
  final int sizeBytes;

  /// Whether the date in the original, or its file date, is in the new file.
  final bool dateKept;

  /// False only when the original had a location that is now gone.
  final bool locationKept;

  /// The original was animated, and only its first picture was used.
  final bool firstFrameOnly;
}

class FailedPhoto extends ConversionResult {
  const FailedPhoto(super.photo, this.reason, [this.detail = '']);

  final FailureReason reason;

  /// Technical text for logs, never shown to the user.
  final String detail;
}
