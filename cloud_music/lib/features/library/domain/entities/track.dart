import '../../../../core/covers/cover_ref.dart';
import 'media_key.dart';

class Track {
  const Track({
    required this.key,
    required this.title,
    required this.artist,
    required this.albumTitle,
    required this.duration,
    this.albumId,
    this.discNo,
    this.trackNo,
    this.suffix,
    this.bitDepth,
    this.sampleRate,
    this.bitRate,
    this.sizeBytes,
    this.coverId,
    this.genre,
    this.addedAt,
    this.gain,
    this.peak,
    this.serverPlays,
    this.serverPlayedAt,
    this.path,
  });

  final MediaKey key;
  final String title;
  final String artist;
  final String albumTitle;
  final Duration duration;
  final String? albumId;
  final int? discNo;
  final int? trackNo;
  final String? suffix;
  final int? bitDepth;
  final int? sampleRate;

  /// kbps
  final int? bitRate;
  final int? sizeBytes;
  final String? coverId;
  final String? genre;
  final DateTime? addedAt;

  /// ReplayGain: số dB cần chỉnh, và đỉnh của bài (1 là mức lớn nhất).
  final double? gain;
  final double? peak;

  /// Lượt nghe server đang giữ. Null khi server không gửi.
  final int? serverPlays;
  final DateTime? serverPlayedAt;

  /// Chỉ có với nhạc trong máy: ổ nhớ, thư mục rồi tên file, như
  /// "phone/Music/a.flac". Ổ khác "phone" là thẻ nhớ.
  final String? path;

  CoverRef? get cover => CoverRef.of(key.accountId, coverId);

  MediaKey? get albumKey => switch (albumId) {
    final id? => MediaKey(key.accountId, id),
    null => null,
  };

  static const _lossless = {'flac', 'alac', 'wav', 'aiff', 'aif', 'ape', 'wv'};

  /// Chỉ phát thẳng được khi nằm trong máy Android; ở server thì nhờ đổi dạng.
  bool get isDsd => const {'dsf', 'dff'}.contains(suffix?.toLowerCase());

  /// "FLAC 24-bit / 96 kHz" hoặc "MP3 320 kbps". Trường nào server không trả
  /// thì bỏ, không đoán.
  String? get quality {
    final format = suffix?.toUpperCase();
    if (format == null || format.isEmpty) return null;
    if (_lossless.contains(suffix!.toLowerCase()) || (bitDepth ?? 0) > 0) {
      final depth = (bitDepth ?? 0) > 0 ? ' $bitDepth-bit' : '';
      final rate = (sampleRate ?? 0) > 0 ? _khz(sampleRate!) : null;
      if (rate == null) return '$format$depth';
      return depth.isEmpty ? '$format $rate' : '$format$depth / $rate';
    }
    return (bitRate ?? 0) > 0 ? '$format $bitRate kbps' : format;
  }

  /// "FLAC 24/96" hoặc "MP3 320", cho chỗ hẹp.
  String? get shortQuality {
    final format = suffix?.toUpperCase();
    if (format == null || format.isEmpty) return null;
    final depth = bitDepth ?? 0;
    final rate = sampleRate ?? 0;
    // DSD chỉ có 1 bit và đo bằng MHz, viết "1/2822.4" chỉ gây khó hiểu.
    if (depth > 1 && rate > 0) return '$format $depth/${_kilo(rate)}';
    if (depth > 0 || _lossless.contains(suffix!.toLowerCase())) return format;
    return (bitRate ?? 0) > 0 ? '$format $bitRate' : format;
  }

  /// "24/96", không có số thì như [shortQuality].
  String? get depthAndRate {
    final (depth, rate) = (bitDepth ?? 0, sampleRate ?? 0);
    return depth > 1 && rate > 0 ? '$depth/${_kilo(rate)}' : shortQuality;
  }

  static String _khz(int hz) => '${_kilo(hz)} kHz';

  static String _kilo(int hz) {
    final khz = hz / 1000;
    return khz == khz.roundToDouble()
        ? '${khz.round()}'
        : khz.toStringAsFixed(1);
  }

  @override
  bool operator ==(Object other) =>
      other is Track &&
      other.key == key &&
      other.title == title &&
      other.artist == artist &&
      other.albumTitle == albumTitle &&
      other.duration == duration &&
      other.albumId == albumId &&
      other.discNo == discNo &&
      other.trackNo == trackNo &&
      other.sizeBytes == sizeBytes &&
      other.coverId == coverId &&
      other.gain == gain &&
      other.path == path;

  @override
  int get hashCode => Object.hash(key, title, artist, duration);
}
