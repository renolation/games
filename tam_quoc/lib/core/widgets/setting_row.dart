import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import 'paper_row.dart';

/// Một dòng tùy chọn: tên, lời giải thích, nút bên phải.
class SettingRow extends StatelessWidget {
  const SettingRow({
    required this.name,
    required this.hint,
    required this.action,
    super.key,
  });

  final String name;
  final String hint;
  final Widget action;

  @override
  Widget build(BuildContext context) => PaperRow(
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: AppTextStyles.body.copyWith(fontSize: 19)),
              Text(
                hint,
                style: AppTextStyles.body.copyWith(
                  fontSize: 15,
                  height: 1.2,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        action,
      ],
    ),
  );
}
