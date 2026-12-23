import 'package:material_ui/material_ui.dart';

/// Cột menu chiếm hết chiều cao (dùng được `Spacer`), nhưng cuộn được khi máy
/// thấp hoặc cỡ chữ hệ thống lớn thay vì tràn màn hình.
class MenuLayout extends StatelessWidget {
  const MenuLayout({
    required this.children,
    this.padding = const EdgeInsets.all(32),
    super.key,
  });

  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: IntrinsicHeight(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: padding,
                    child: Column(children: children),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
