import 'dart:async';

import 'package:flutter/widgets.dart';

/// Dựng lại mỗi giây, cho đồng hồ đếm.
class EverySecond extends StatefulWidget {
  const EverySecond(this.builder, {super.key});

  final WidgetBuilder builder;

  @override
  State<EverySecond> createState() => _EverySecondState();
}

class _EverySecondState extends State<EverySecond> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context);
}
