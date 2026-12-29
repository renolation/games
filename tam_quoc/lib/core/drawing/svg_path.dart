import 'dart:ui';

final _token = RegExp(r'[A-Z]|-?(?:\d+\.?\d*|\.\d+)');

/// Đổi chuỗi `d` của thẻ path thành [Path]. Chỉ hiểu lệnh tọa độ tuyệt đối
/// M, L, Q, C, Z, là những gì `tool/build_icons.py` ghi ra.
Path parseSvgPath(String data) {
  final tokens = [for (final match in _token.allMatches(data)) match[0]!];
  final path = Path();
  var next = 0;
  var command = '';

  double number() => double.parse(tokens[next++]);

  while (next < tokens.length) {
    if (double.tryParse(tokens[next]) == null) command = tokens[next++];
    switch (command) {
      case 'M':
        path.moveTo(number(), number());
      case 'L':
        path.lineTo(number(), number());
      case 'Q':
        path.quadraticBezierTo(number(), number(), number(), number());
      case 'C':
        path.cubicTo(
          number(),
          number(),
          number(),
          number(),
          number(),
          number(),
        );
      case 'Z':
        path.close();
      default:
        throw FormatException('Unsupported path command "$command"', data);
    }
  }
  return path;
}
