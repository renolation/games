/// Which part of the app can decode or encode a format.
enum Codec {
  /// The phone's own decoder or encoder.
  system,

  /// The `image` package, in Dart.
  dart,
}

/// Every photo format the app knows, with what can be done with it.
enum PhotoFormat {
  jpg('JPG', 'jpg', 'image/jpeg', Codec.system, Codec.system),
  png('PNG', 'png', 'image/png', Codec.system, Codec.system),
  webp('WebP', 'webp', 'image/webp', Codec.system, Codec.system),
  heic('HEIC', 'heic', 'image/heic', Codec.system, Codec.system),
  avif('AVIF', 'avif', 'image/avif', Codec.system, null),
  tiff('TIFF', 'tiff', 'image/tiff', Codec.dart, Codec.dart),
  gif('GIF', 'gif', 'image/gif', Codec.system, Codec.dart),
  bmp('BMP', 'bmp', 'image/bmp', Codec.system, Codec.dart),
  ico('ICO', 'ico', 'image/x-icon', Codec.dart, Codec.dart),
  tga('TGA', 'tga', 'image/x-tga', Codec.dart, Codec.dart),
  psd('PSD', 'psd', 'image/vnd.adobe.photoshop', Codec.dart, null),
  pnm('PNM', 'pnm', 'image/x-portable-anymap', Codec.dart, null),
  exr('EXR', 'exr', 'image/x-exr', Codec.dart, null);

  const PhotoFormat(
    this.label,
    this.extension,
    this.mimeType,
    this.reader,
    this.writer,
  );

  final String label;

  /// Extension given to new files, without a dot.
  final String extension;
  final String mimeType;
  final Codec reader;

  /// Null when the app cannot write this format.
  final Codec? writer;

  /// Formats offered as output, before asking what this phone supports.
  static final outputs = [
    for (final f in values)
      if (f.writer != null) f,
  ];

  /// Whether the user can trade quality for size.
  bool get hasQuality => switch (this) {
    jpg || webp || heic => true,
    _ => false,
  };

  /// Whether the new file can carry the capture date and the location.
  bool get keepsMetadata => switch (this) {
    jpg || png || webp || heic || tiff => true,
    _ => false,
  };

  /// Transparent parts become white in the other formats.
  bool get keepsTransparency => switch (this) {
    jpg || bmp || gif => false,
    _ => true,
  };

  /// Longest side a new file may have, or null for no limit.
  int? get maxSide => this == ico ? 256 : null;

  static const _mimeAliases = {
    'image/jpg': jpg,
    'image/heif': heic,
    'image/heic-sequence': heic,
    'image/heif-sequence': heic,
    'image/x-ms-bmp': bmp,
    'image/vnd.microsoft.icon': ico,
    'image/ico': ico,
    'image/x-targa': tga,
    'image/tga': tga,
    'image/x-photoshop': psd,
    'image/psd': psd,
    'application/x-photoshop': psd,
    'image/x-portable-pixmap': pnm,
    'image/x-portable-graymap': pnm,
    'image/x-portable-bitmap': pnm,
    'image/aces': exr,
  };

  static const _extensionAliases = {
    'jpeg': jpg,
    'jpe': jpg,
    'jfif': jpg,
    'heif': heic,
    'hif': heic,
    'tif': tiff,
    'dib': bmp,
    'ppm': pnm,
    'pgm': pnm,
    'pbm': pnm,
  };

  /// Best guess from what the system says. It is only used to show and filter
  /// photos: the decoder is chosen from the bytes, see `sniffFormat`.
  static PhotoFormat? guess({String? mimeType, required String name}) {
    final mime = mimeType?.toLowerCase();
    for (final f in values) {
      if (f.mimeType == mime) return f;
    }
    final alias = _mimeAliases[mime];
    if (alias != null) return alias;
    // A MIME type the app does not know, such as a RAW one, is not overruled
    // by the extension unless it says nothing.
    if (mime != null &&
        mime != 'application/octet-stream' &&
        mime != 'image/*') {
      return null;
    }
    final dot = name.lastIndexOf('.');
    if (dot < 0) return null;
    final extension = name.substring(dot + 1).toLowerCase();
    for (final f in values) {
      if (f.extension == extension) return f;
    }
    return _extensionAliases[extension];
  }
}
