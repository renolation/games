import 'package:material_ui/material_ui.dart';

/// Chuyển màn bằng cách mờ dần thay cho hiệu ứng trượt mặc định, cho êm mắt
/// giữa các màn menu và vào trận.
class FadePageRoute<T> extends PageRouteBuilder<T> {
  FadePageRoute({required WidgetBuilder builder, required super.settings})
    : super(
        transitionDuration: const Duration(milliseconds: 240),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (context, _, _) => builder(context),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      );
}
