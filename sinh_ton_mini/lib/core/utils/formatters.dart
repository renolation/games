/// 130 -> `2:10`.
String formatClock(int totalSeconds) {
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  return '${totalSeconds ~/ 60}:$seconds';
}

/// 1800 -> `1.800`, theo cách viết số của tiếng Việt.
String formatThousands(int value) {
  return value.toString().replaceAllMapped(
    RegExp(r'\B(?=(\d{3})+(?!\d))'),
    (_) => '.',
  );
}
