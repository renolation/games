import 'dart:typed_data';
import 'dart:ui';

/// Draws the same small landscape each time for the same photo.
class SamplePictures {
  final _cache = <int, Future<Uint8List?>>{};

  Future<Uint8List?> load(String uri, int pixels) {
    final number = int.tryParse(uri.split(':').last) ?? 0;
    return _cache.putIfAbsent(number, () => _draw(number));
  }

  /// Sky, sun, mountain and meadow.
  static const _colours = [
    [0xFFA8D3E8, 0xFFF3DFA2, 0xFF417C5A, 0xFF2A5240],
    [0xFFDDE8C8, 0xFFF7D774, 0xFF8FAE5D, 0xFF5F803D],
    [0xFF5E7FB4, 0xFFF2C1AC, 0xFF2D3F6B, 0xFF1C2845],
    [0xFF8CC7BF, 0xFFF8F0CF, 0xFFD9B77D, 0xFFB48A4E],
    [0xFFC8DCF2, 0xFFFFFFFF, 0xFF8FA6BF, 0xFF5B738C],
    [0xFFF3B388, 0xFFFBE3A0, 0xFF7A4B66, 0xFF45304F],
  ];

  Future<Uint8List?> _draw(int n) async {
    const size = 480.0;
    final c = [for (final v in _colours[n % _colours.length]) Color(v)];
    final shift = (n * 37 % 100) / 100;
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawRect(const Rect.fromLTWH(0, 0, size, size), Paint()..color = c[0])
      ..drawCircle(
        Offset(size * (0.15 + 0.6 * shift), size * 0.24),
        size * (0.06 + 0.06 * shift),
        Paint()..color = c[1],
      );
    final mountain = Path()
      ..moveTo(0, size * (0.62 - 0.2 * shift))
      ..lineTo(size * (0.25 + 0.2 * shift), size * 0.36)
      ..lineTo(size * (0.6 + 0.1 * shift), size * 0.6)
      ..lineTo(size, size * (0.38 + 0.1 * shift))
      ..lineTo(size, size)
      ..lineTo(0, size)
      ..close();
    final meadow = Path()
      ..moveTo(0, size * 0.76)
      ..quadraticBezierTo(size * 0.45, size * 0.64, size, size * 0.8)
      ..lineTo(size, size)
      ..lineTo(0, size)
      ..close();
    canvas
      ..drawPath(mountain, Paint()..color = c[2])
      ..drawPath(meadow, Paint()..color = c[3]);
    final image = await recorder.endRecording().toImage(
      size.toInt(),
      size.toInt(),
    );
    final bytes = await image.toByteData(format: ImageByteFormat.png);
    image.dispose();
    return bytes?.buffer.asUint8List();
  }
}
