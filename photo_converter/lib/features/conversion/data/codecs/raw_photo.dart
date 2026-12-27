import 'dart:typed_data';

/// Upright pixels, 8 bits each of red, green, blue and alpha in sRGB. Alpha is
/// not multiplied into the colors.
class RawPhoto {
  const RawPhoto({
    required this.width,
    required this.height,
    required this.rgba,
  });

  final int width;
  final int height;
  final Uint8List rgba;

  bool get hasTransparency {
    for (var i = 3; i < rgba.length; i += 4) {
      if (rgba[i] != 255) return true;
    }
    return false;
  }
}

/// The facts about a photo that must survive a conversion.
class PhotoMetadata {
  const PhotoMetadata({
    this.dateTimeOriginal,
    this.offsetTimeOriginal,
    this.latitude,
    this.longitude,
    this.altitude,
    this.make,
    this.model,
  });

  factory PhotoMetadata.fromMap(Map<String, Object?> map) => PhotoMetadata(
    dateTimeOriginal: map['dateTimeOriginal'] as String?,
    offsetTimeOriginal: map['offsetTimeOriginal'] as String?,
    latitude: map['latitude'] as double?,
    longitude: map['longitude'] as double?,
    altitude: map['altitude'] as double?,
    make: map['make'] as String?,
    model: map['model'] as String?,
  );

  /// EXIF form, `2026:12:25 08:15:30`, in the local time of the place.
  final String? dateTimeOriginal;

  /// Such as `+07:00`.
  final String? offsetTimeOriginal;
  final double? latitude;
  final double? longitude;
  final double? altitude;
  final String? make;
  final String? model;

  bool get hasLocation => latitude != null && longitude != null;

  Map<String, Object?> toMap() => {
    'dateTimeOriginal': dateTimeOriginal,
    'offsetTimeOriginal': offsetTimeOriginal,
    'latitude': latitude,
    'longitude': longitude,
    'altitude': altitude,
    'make': make,
    'model': model,
  };
}
