import 'dart:math';

import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_layout.dart';

/// Khung chung của cả app: bên trong luôn rộng đúng 390 điểm như canvas, chiều
/// cao thay đổi theo máy. Máy bè (tablet) thì khung nằm giữa.
///
/// Đặt ở `MaterialApp.builder` để cửa sổ và thông báo cũng cùng tỉ lệ.
class GameStage extends StatelessWidget {
  const GameStage({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screen = media.size;
    if (screen.isEmpty) return const SizedBox.shrink();
    final scale = min(
      screen.width / AppLayout.width,
      screen.height / AppLayout.minHeight,
    );
    final stage = Size(AppLayout.width, screen.height / scale);
    return ColoredBox(
      color: AppColors.ink,
      child: Center(
        child: SizedBox(
          width: stage.width * scale,
          height: screen.height,
          child: FittedBox(
            child: SizedBox.fromSize(
              size: stage,
              child: MediaQuery(
                data: media.copyWith(
                  size: stage,
                  padding: media.padding / scale,
                  viewPadding: media.viewPadding / scale,
                  viewInsets: media.viewInsets / scale,
                  devicePixelRatio: media.devicePixelRatio * scale,
                  textScaler: media.textScaler.clamp(
                    maxScaleFactor: AppLayout.maxTextScale,
                  ),
                ),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
