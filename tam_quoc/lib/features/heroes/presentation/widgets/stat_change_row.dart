import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/formatters.dart';

/// Một chỉ số trước và sau khi nâng; [after] null khi không nâng được nữa.
class StatChangeRow extends StatelessWidget {
  const StatChangeRow(this.label, this.before, this.after, {super.key});

  final String label;
  final int before;
  final int? after;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 4),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.paperLine)),
    ),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        Text(formatThousands(before)),
        if (after case final after?) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: Icon(
              Icons.arrow_forward_rounded,
              size: 16,
              color: AppColors.textMuted,
            ),
          ),
          Text(
            formatThousands(after),
            style: const TextStyle(color: AppColors.good),
          ),
        ],
      ],
    ),
  );
}
