import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';
import 'layout.dart';

/// Dòng cài đặt có công tắc.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.body,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String body;
  final bool value;

  /// Null thì công tắc mờ đi, không bấm được.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => DividedRow(
    child: SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(body, style: Theme.of(context).textTheme.bodyMedium),
      value: value,
      onChanged: onChanged,
    ),
  );
}

/// Dòng cài đặt mở sang màn khác.
class LinkRow extends StatelessWidget {
  const LinkRow({
    super.key,
    required this.title,
    this.body,
    required this.onTap,
  });

  final String title;
  final String? body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => DividedRow(
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      subtitle: body == null
          ? null
          : Text(body!, style: Theme.of(context).textTheme.bodyMedium),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: context.colors.textMuted,
      ),
      onTap: onTap,
    ),
  );
}

class DividedRow extends StatelessWidget {
  const DividedRow({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: screenPadding),
    child: Column(
      children: [
        child,
        Divider(height: 1, color: context.colors.outline),
      ],
    ),
  );
}
