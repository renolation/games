import 'package:material_ui/material_ui.dart';

import '../app_text_styles.dart';

/// Main text of a screen. It is large to begin with, so it grows less than
/// other text: at twice the size single words would no longer fit in a line.
class Headline extends StatelessWidget {
  const Headline(
    this.text, {
    super.key,
    this.style = AppTextStyles.headline,
    this.announceChanges = false,
  });

  static const maxScale = 1.35;

  final String text;
  final TextStyle style;

  /// Lets a screen reader read the text again when it changes.
  final bool announceChanges;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    liveRegion: announceChanges,
    child: Text(
      text,
      style: style,
      textScaler: MediaQuery.textScalerOf(context)
          .clamp(maxScaleFactor: maxScale),
    ),
  );
}
