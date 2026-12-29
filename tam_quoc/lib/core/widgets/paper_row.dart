import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';

/// Một hàng trên giấy, có nét kẻ bên dưới.
class PaperRow extends StatelessWidget {
  const PaperRow({
    required this.child,
    this.padding = const EdgeInsets.symmetric(vertical: 9),
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.paperLine)),
    ),
    child: child,
  );
}
