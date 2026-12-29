import 'package:material_ui/material_ui.dart';

import '../constants/app_assets.dart';
import '../constants/app_colors.dart';

/// Khung của một màn: tranh nền, thanh trên, nội dung, thanh dưới.
///
/// [header] và [bottom] tự chừa chỗ cho tai thỏ và vạch vuốt; [body] nằm gọn
/// giữa hai thanh.
class GameScaffold extends StatelessWidget {
  const GameScaffold({
    required this.background,
    required this.body,
    this.header,
    this.bottom,
    this.shade,
    super.key,
  });

  final GameBackground background;
  final Widget body;
  final Widget? header;
  final Widget? bottom;

  /// Lớp tối phủ kín tranh nền, kể cả sau tai thỏ.
  final Decoration? shade;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.deepTeal,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            background.path,
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            excludeFromSemantics: true,
          ),
          if (shade case final shade?) DecoratedBox(decoration: shade),
          Column(
            children: [
              ?header,
              Expanded(
                child: SafeArea(
                  top: header == null,
                  bottom: bottom == null,
                  child: body,
                ),
              ),
              ?bottom,
            ],
          ),
        ],
      ),
    );
  }
}
