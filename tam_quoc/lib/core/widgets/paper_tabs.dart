import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import 'coach_target.dart';
import 'game_tap.dart';

/// Hàng thẻ gắn trên mép tấm giấy.
class PaperTabs extends StatelessWidget {
  const PaperTabs({
    required this.labels,
    required this.current,
    required this.onSelected,
    this.spot,
    super.key,
  });

  final List<String> labels;
  final int current;
  final ValueChanged<int> onSelected;

  /// Tên cho hướng dẫn chỉ vào từng thẻ: `<spot>.<số thứ tự>`.
  final String? spot;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final (index, label) in labels.indexed)
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(left: index == 0 ? 0 : 4),
            child: _target(
              index,
              GameTap(
                onTap: () => onSelected(index),
                selected: index == current,
                label: label,
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(4),
                    ),
                    border: Border.all(color: AppColors.ink, width: 2),
                    color: index == current ? null : AppColors.deepTeal,
                    gradient: index == current
                        ? const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFFE9C878), Color(0xFFC39A4A)],
                          )
                        : null,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: AppTextStyles.display(
                        17,
                        color: index == current
                            ? AppColors.ink
                            : AppColors.paper,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );

  Widget _target(int index, Widget child) =>
      spot == null ? child : CoachTarget('$spot.$index', child: child);
}
