import 'photo_format.dart';

enum PhotoQuality {
  ultra(100),
  high(92),
  medium(80),
  small(65);

  const PhotoQuality(this.value);

  /// Encoder quality for JPG, HEIC and lossy WebP.
  final int value;
}

/// Folder new photos go to. [uri] is null for the default one.
class SaveFolder {
  const SaveFolder({required this.label, this.uri});

  static const standard = SaveFolder(label: 'Pictures/Converted');
  static const _downloads = SaveFolder(label: 'Download/Converted');

  /// Shown to the user. Without [uri] also the path in the shared storage.
  final String label;
  final String? uri;

  @override
  bool operator ==(Object other) =>
      other is SaveFolder && other.label == label && other.uri == uri;

  @override
  int get hashCode => Object.hash(label, uri);
}

/// What the user wants from a conversion.
class ConversionSettings {
  const ConversionSettings({
    this.format = PhotoFormat.jpg,
    this.quality = PhotoQuality.high,
    this.keepName = true,
    this.keepDate = true,
    this.keepLocation = true,
    this.folder = SaveFolder.standard,
  });

  final PhotoFormat format;
  final PhotoQuality quality;
  final bool keepName;
  final bool keepDate;
  final bool keepLocation;
  final SaveFolder folder;

  /// Where photos of this format really go. Android takes no TGA in its photo
  /// folders, only in Download or a folder the user chose.
  SaveFolder get outputFolder =>
      folder == SaveFolder.standard && format == PhotoFormat.tga
      ? SaveFolder._downloads
      : folder;

  /// Ultra leaves a photo untouched when it already has the wanted format and
  /// nothing has to be removed from it.
  bool copiesUnchanged(PhotoFormat source) =>
      quality == PhotoQuality.ultra &&
      format.hasQuality &&
      source == format &&
      keepDate &&
      keepLocation;

  ConversionSettings copyWith({
    PhotoFormat? format,
    PhotoQuality? quality,
    bool? keepName,
    bool? keepDate,
    bool? keepLocation,
    SaveFolder? folder,
  }) => ConversionSettings(
    format: format ?? this.format,
    quality: quality ?? this.quality,
    keepName: keepName ?? this.keepName,
    keepDate: keepDate ?? this.keepDate,
    keepLocation: keepLocation ?? this.keepLocation,
    folder: folder ?? this.folder,
  );

  @override
  bool operator ==(Object other) =>
      other is ConversionSettings &&
      other.format == format &&
      other.quality == quality &&
      other.keepName == keepName &&
      other.keepDate == keepDate &&
      other.keepLocation == keepLocation &&
      other.folder == folder;

  @override
  int get hashCode =>
      Object.hash(format, quality, keepName, keepDate, keepLocation, folder);
}
