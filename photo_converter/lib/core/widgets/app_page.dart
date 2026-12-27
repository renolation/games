import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../app_strings.dart';
import '../app_text_styles.dart';
import 'headline.dart';

const pagePadding = 20.0;

/// Keeps lines readable on tablets and unfolded phones.
const _maxWidth = 600.0;

/// Common frame of a screen: a header, content that scrolls, and buttons that
/// stay at the bottom while there is room for them.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    this.title,
    this.isHome = false,
    this.onClose,
    this.action,
    this.bottom = const [],
    this.header,
    required this.children,
  }) : slivers = null;

  /// For long lists. [slivers] get no padding of their own.
  const AppPage.slivers({
    super.key,
    this.title,
    this.action,
    this.bottom = const [],
    this.header,
    required List<Widget> this.slivers,
  }) : isHome = false,
       onClose = null,
       children = const [];

  final String? title;

  /// Shows no back button.
  final bool isHome;

  /// Shows a cross at the end instead of a back button.
  final VoidCallback? onClose;
  final Widget? action;
  final List<Widget> bottom;

  /// Fixed part under the title.
  final Widget? header;
  final List<Widget> children;
  final List<Widget>? slivers;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // With very large text, or little height, fixed buttons would leave no
    // room for the content.
    final fixedBottom =
        bottom.length < 2 ||
        (media.textScaler.scale(16) <= 24 && media.size.height >= 560);
    final buttons = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, button) in bottom.indexed) ...[
          if (i > 0) const SizedBox(height: 10),
          button,
        ],
      ],
    );
    final list = slivers;
    return Scaffold(
      // Notes appear above this bar, so they never cover the buttons.
      bottomNavigationBar: !fixedBottom || bottom.isEmpty
          ? null
          : SafeArea(
              top: false,
              child: Align(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: _maxWidth),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      pagePadding,
                      8,
                      pagePadding,
                      16,
                    ),
                    child: buttons,
                  ),
                ),
              ),
            ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _TopBar(
                  title: title,
                  isHome: isHome,
                  onClose: onClose,
                  action: action,
                ),
                ?header,
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      if (list != null)
                        ...list
                      else
                        SliverPadding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: pagePadding,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: children,
                            ),
                          ),
                        ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(pagePadding),
                          child: fixedBottom ? null : buttons,
                        ),
                      ),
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
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.isHome,
    required this.onClose,
    required this.action,
  });

  final String? title;
  final bool isHome;
  final VoidCallback? onClose;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final showsBack = !isHome && onClose == null;
    return Padding(
      padding: EdgeInsets.fromLTRB(showsBack ? 6 : pagePadding, 6, 8, 6),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            if (showsBack)
              IconButton(
                tooltip: AppStrings.back,
                color: AppColors.text,
                onPressed: () => Navigator.maybePop(context),
                icon: const Icon(Icons.arrow_back_ios_new, size: 20),
              ),
            Expanded(
              child: title == null
                  ? const SizedBox()
                  : Headline(title!, style: AppTextStyles.title),
            ),
            // Must not push the title off a small screen with large text.
            if (action != null) Flexible(flex: 0, child: action!),
            if (onClose != null)
              IconButton(
                tooltip: AppStrings.close,
                color: AppColors.text,
                onPressed: onClose,
                icon: const Icon(Icons.close, size: 26),
              ),
          ],
        ),
      ),
    );
  }
}

void showNote(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
