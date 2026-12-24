import 'dart:ui';

final _token = RegExp(r'[A-Za-z]|-?(?:\d+\.?\d*|\.\d+)');

/// Đổi chuỗi `d` của thẻ path trong bản vẽ SVG thành [Path]. Chỉ hiểu các lệnh
/// tọa độ tuyệt đối mà bản vẽ dùng: M, L, H, V, Q, C, A, Z.
Path parseSvgPath(String data) {
  final tokens = [for (final match in _token.allMatches(data)) match[0]!];
  final path = Path();
  var next = 0;
  var command = '';
  var x = 0.0;
  var y = 0.0;

  double number() => double.parse(tokens[next++]);
  Offset point() => Offset(x = number(), y = number());

  while (next < tokens.length) {
    if (double.tryParse(tokens[next]) == null) command = tokens[next++];
    switch (command) {
      case 'M':
        final to = point();
        path.moveTo(to.dx, to.dy);
        // Các cặp số tiếp theo sau M là đoạn thẳng.
        command = 'L';
      case 'L':
        final to = point();
        path.lineTo(to.dx, to.dy);
      case 'H':
        path.lineTo(x = number(), y);
      case 'V':
        path.lineTo(x, y = number());
      case 'Q':
        final control = point();
        final to = point();
        path.quadraticBezierTo(control.dx, control.dy, to.dx, to.dy);
      case 'C':
        final first = point();
        final second = point();
        final to = point();
        path.cubicTo(first.dx, first.dy, second.dx, second.dy, to.dx, to.dy);
      case 'A':
        final radius = Radius.elliptical(number(), number());
        final rotation = number();
        final largeArc = number() != 0;
        final clockwise = number() != 0;
        path.arcToPoint(
          point(),
          radius: radius,
          rotation: rotation,
          largeArc: largeArc,
          clockwise: clockwise,
        );
      case 'Z':
        path.close();
      default:
        throw FormatException('Unsupported path command', data);
    }
  }
  return path;
}
