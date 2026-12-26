import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'layout.dart';

/// Hàng nút tròn cuộn ngang, chọn một.
class ChoiceChips<T> extends StatelessWidget {
  const ChoiceChips({
    super.key,
    required this.values,
    required this.labelOf,
    required this.selected,
    required this.onSelected,
    this.trailing,
  });

  final List<T> values;
  final String Function(T value) labelOf;
  final T? selected;
  final ValueChanged<T> onSelected;

  /// Nút thêm ở cuối hàng. Có nó thì các nút chữ thu gọn lại để cùng vừa màn.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: screenPadding),
      child: Row(
        spacing: trailing == null ? 8 : 5,
        children: [
          for (final value in values)
            Semantics(
              selected: value == selected,
              child: TextButton(
                onPressed: () => onSelected(value),
                style: TextButton.styleFrom(
                  shape: const StadiumBorder(),
                  padding: EdgeInsets.symmetric(
                    horizontal: trailing == null ? 16 : 10,
                  ),
                  backgroundColor: value == selected
                      ? colors.text
                      : colors.surfaceMuted,
                  foregroundColor: value == selected
                      ? colors.background
                      : colors.text,
                ),
                child: Text(labelOf(value)),
              ),
            ),
          ?trailing,
        ],
      ),
    );
  }
}
