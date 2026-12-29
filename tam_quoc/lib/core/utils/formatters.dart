import '../constants/app_strings.dart';

/// 1800 -> `1.800`, theo cách viết số của tiếng Việt.
String formatThousands(int value) {
  return value.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
}

/// Số gọn cho chỗ hẹp: 9.500 -> `9.500`, 346.000 -> `34,6 vạn`.
///
/// Làm tròn xuống để không bao giờ hiện nhiều hơn số người chơi thật có.
String formatCompact(int value) {
  if (value < 10000) return formatThousands(value);
  final tenths = value ~/ 1000;
  final whole = formatThousands(tenths ~/ 10);
  // Từ một nghìn vạn trở lên thì phần lẻ không còn đáng kể.
  final showsTenth = tenths % 10 != 0 && tenths < 10000;
  return AppStrings.tenThousands(showsTenth ? '$whole,${tenths % 10}' : whole);
}

/// Đếm giờ dạng `03:20:31`. Thời gian âm hiện là `00:00:00`.
String formatCountdown(Duration duration) {
  final seconds = duration.isNegative ? 0 : duration.inSeconds;
  String two(int value) => value.toString().padLeft(2, '0');
  return '${two(seconds ~/ 3600)}:${two(seconds ~/ 60 % 60)}:${two(seconds % 60)}';
}

/// Số có một chữ số lẻ, bỏ phần lẻ khi bằng 0: 55,2 hoặc 40.
String formatDecimal(double value) {
  final tenths = (value * 10).round();
  final whole = formatThousands(tenths ~/ 10);
  return tenths % 10 == 0 ? whole : '$whole,${tenths % 10}';
}
