import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../../../../core/app_colors.dart';
import '../../../../core/app_strings.dart';

/// One block per photo, or per share of a large batch.
class ProgressSegments extends StatelessWidget {
  const ProgressSegments({super.key, required this.done, required this.total});

  static const _most = 24;

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final count = max(1, min(total, _most));
    // Rounded down, so that the bar is only full when everything is done.
    final filled = total == 0 ? 0 : done * count ~/ total;
    return Semantics(
      label: AppStrings.converting,
      value: AppStrings.progress(done, total),
      child: Row(
        spacing: 3,
        children: [
          for (var i = 0; i < count; i++)
            Expanded(
              child: Container(
                height: 14,
                decoration: BoxDecoration(
                  color: i < filled ? AppColors.text : AppColors.line,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
