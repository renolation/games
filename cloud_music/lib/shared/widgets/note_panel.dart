import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_colors.dart';

/// Lời giải thích trên nền xám.
class NotePanel extends StatelessWidget {
  const NotePanel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    decoration: BoxDecoration(
      color: context.colors.surfaceMuted,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      text,
      style: Theme.of(context).textTheme.bodyMedium
          ?.copyWith(color: context.colors.text, height: 1.45),
    ),
  );
}
