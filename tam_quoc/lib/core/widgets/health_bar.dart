import 'package:flutter/widgets.dart';

import 'ink_progress_bar.dart';

/// Máu còn lại của một tướng: xanh, sắp gục thì đỏ cam.
class HealthBar extends StatelessWidget {
  const HealthBar(this.ratio, {this.height = 8, super.key});

  final double ratio;
  final double height;

  @override
  Widget build(BuildContext context) => InkProgressBar(
    ratio,
    height: height,
    colors: ratio < 0.35
        ? const [Color(0xFFD9742B), Color(0xFFB5451F)]
        : const [Color(0xFF7CC08A), Color(0xFF3E8A5A)],
  );
}
