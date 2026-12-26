import '../../library/domain/entities/track.dart';

/// Tần số và số bit của một file, hoặc của tiếng app đang gửi đi.
class SoundFormat {
  const SoundFormat({this.sampleRate, this.bits, this.isFloat = false});

  final int? sampleRate;

  /// Null khi định dạng không có số bit cố định, như MP3.
  final int? bits;
  final bool isFloat;
}

abstract interface class SoundFormatReader {
  /// Đọc phần đầu của file trong máy. Null khi không đọc được.
  Future<SoundFormat?> file(Uri source);

  /// Lấy từ chính luồng tiếng đang mở. Null khi chưa mở hoặc không biết.
  Future<SoundFormat?> output();
}

/// "FLAC, 48 kHz, 24-bit, 1654 kbps". Phần nào không biết thì bỏ, không đoán.
String? describeFile(Track track, SoundFormat? read) {
  final suffix = track.suffix;
  final rate = read?.sampleRate ?? track.sampleRate ?? 0;
  final bits = read?.bits ?? track.bitDepth ?? 0;
  final kbps = track.bitRate ?? _averageKbps(track);
  final parts = [
    if (suffix != null && suffix.isNotEmpty) suffix.toUpperCase(),
    if (rate > 0) describeRate(rate),
    if (bits > 0) '$bits-bit',
    if (kbps != null && kbps > 0) '$kbps kbps',
  ];
  return parts.isEmpty ? null : parts.join(', ');
}

/// Tính cả ảnh bìa nằm trong file, nên có thể cao hơn thật một chút.
int? _averageKbps(Track track) {
  final (size, length) = (track.sizeBytes, track.duration.inMilliseconds);
  return size == null || length <= 0 ? null : (size * 8 / length).round();
}

/// "48 kHz, 24-bit". Tiếng đi qua bộ trộn của máy thì chỉ biết tần số.
String? describeOutput(SoundFormat? output) => switch (output) {
  SoundFormat(sampleRate: final rate?, :final bits, :final isFloat)
      when rate > 0 =>
    [
      describeRate(rate),
      if (bits != null && bits > 0) '$bits-bit${isFloat ? ' float' : ''}',
    ].join(', '),
  _ => null,
};

/// DSD đo bằng MHz, còn lại bằng kHz.
String describeRate(int hertz) {
  final (value, unit) = hertz >= 1000000
      ? (hertz / 1000000, 'MHz')
      : (hertz / 1000, 'kHz');
  final text = value == value.roundToDouble()
      ? '${value.round()}'
      : value.toStringAsFixed(1);
  return '$text $unit';
}
