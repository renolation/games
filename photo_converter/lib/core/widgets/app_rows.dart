import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../app_text_styles.dart';

/// Line with an icon, two texts and something at the end.
class InfoRow extends StatelessWidget {
  const InfoRow({
    super.key,
    this.icon,
    required this.title,
    this.detail,
    this.trailing,
    this.onTap,
  });

  final IconData? icon;
  final String title;
  final String? detail;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final row = Container(
      constraints: const BoxConstraints(minHeight: 64),
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 24, color: AppColors.text),
            const SizedBox(width: 14),
          ],
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.row),
                if (detail != null) Text(detail!, style: AppTextStyles.detail),
              ],
            ),
          ),
          if (trailing != null)
            Padding(padding: const EdgeInsets.only(left: 12), child: trailing)
          else if (onTap != null)
            const Icon(Icons.chevron_right, color: AppColors.secondaryText),
        ],
      ),
    );
    if (onTap == null) return MergeSemantics(child: row);
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: InkWell(onTap: onTap, child: row),
      ),
    );
  }
}

/// One of several choices. Name and explanation share a line when they fit.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.title,
    required this.detail,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 60),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              RadioMark(selected: selected),
              const SizedBox(width: 14),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  children: [
                    Text(title, style: AppTextStyles.row),
                    Text(detail, style: AppTextStyles.detail),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class RadioMark extends StatelessWidget {
  const RadioMark({super.key, required this.selected});

  final bool selected;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 120),
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: selected ? AppColors.text : AppColors.outline,
        width: selected ? 7 : 1.5,
      ),
    ),
  );
}

class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.detail,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String detail;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      onTap: () => onChanged(!value),
      child: InfoRow(
        title: title,
        detail: detail,
        trailing: Switch(
          value: value,
          onChanged: onChanged,
          thumbColor: const WidgetStatePropertyAll(AppColors.background),
          thumbIcon: const WidgetStatePropertyAll(Icon(null)),
          trackColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.text
                : AppColors.outline,
          ),
          trackOutlineColor: const WidgetStatePropertyAll(Color(0x00000000)),
        ),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.top = 28});

  final String text;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(top: top, bottom: 8),
    child: Semantics(
      header: true,
      child: Text(text, style: AppTextStyles.section),
    ),
  );
}
