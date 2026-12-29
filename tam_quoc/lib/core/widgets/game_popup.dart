import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../constants/app_text_styles.dart';
import 'game_tap.dart';
import 'paper_panel.dart';

/// Mở một cửa sổ giấy giữa màn. Trả về giá trị truyền cho `Navigator.pop`,
/// hoặc null khi người chơi đóng cửa sổ.
Future<T?> showGamePopup<T>(
  BuildContext context, {
  required String title,
  required WidgetBuilder builder,
  List<Widget> Function(BuildContext context)? actions,
}) => showGeneralDialog<T>(
  context: context,
  barrierDismissible: true,
  barrierLabel: AppStrings.close,
  barrierColor: AppColors.scrim,
  transitionDuration: const Duration(milliseconds: 160),
  pageBuilder: (context, _, _) => GamePopup(
    title: title,
    actions: actions?.call(context) ?? const [],
    child: Builder(builder: builder),
  ),
  transitionBuilder: (_, animation, _, child) => FadeTransition(
    opacity: animation,
    child: ScaleTransition(
      scale: Tween(
        begin: 0.94,
        end: 1.0,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
      child: child,
    ),
  ),
);

/// Cửa sổ có dải tên màu đỏ và nút đóng. Nội dung dài thì cuộn, hàng nút luôn
/// nằm lại ở đáy.
class GamePopup extends StatelessWidget {
  const GamePopup({
    required this.title,
    required this.child,
    this.actions = const [],
    super.key,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;

  /// Phần dải tên nhô lên khỏi tấm giấy.
  static const _overhang = 26.0;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: Center(
        child: Material(
          type: MaterialType.transparency,
          textStyle: AppTextStyles.body,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: _overhang),
                child: PaperPanel(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(18, 36, 18, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: SingleChildScrollView(child: child)),
                      if (actions.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 12,
                          runSpacing: 10,
                          children: actions,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              _TitleRibbon(title),
              Positioned(
                right: 0,
                top: 4,
                child: GameTap(
                  onTap: () => Navigator.pop(context),
                  label: AppStrings.close,
                  child: Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.deepTeal,
                      border: Border.all(color: AppColors.gold, width: 2),
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 28,
                      color: AppColors.textOnDark,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TitleRibbon extends StatelessWidget {
  const _TitleRibbon(this.title);

  final String title;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 220,
    height: 50,
    child: CustomPaint(
      painter: const _RibbonPainter(),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(26, 4, 26, 6),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: AppTextStyles.display(25, color: AppColors.textOnDark),
            ),
          ),
        ),
      ),
    ),
  );
}

class _RibbonPainter extends CustomPainter {
  const _RibbonPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final outer = _hexagon(4, 22, 4, 46, size.width);
    final inner = _hexagon(12, 26, 9, 41, size.width);
    canvas
      ..drawPath(outer, Paint()..color = AppColors.ribbon)
      ..drawPath(
        outer,
        Paint()
          ..color = AppColors.ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      )
      ..drawPath(
        inner,
        Paint()
          ..color = AppColors.gold
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  static Path _hexagon(
    double tip,
    double shoulder,
    double top,
    double bottom,
    double width,
  ) => Path()
    ..moveTo(tip, 25)
    ..lineTo(shoulder, top)
    ..lineTo(width - shoulder, top)
    ..lineTo(width - tip, 25)
    ..lineTo(width - shoulder, bottom)
    ..lineTo(shoulder, bottom)
    ..close();

  @override
  bool shouldRepaint(_RibbonPainter oldDelegate) => false;
}
