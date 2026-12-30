import 'dart:async';

import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

OverlayEntry? _current;

/// Thông báo ngắn ở gần đáy màn, tự tắt, nổi trên cả cửa sổ đang mở và không
/// chặn thao tác. Cái mới thay cái cũ ngay.
void showGameToast(BuildContext context, String message) =>
    showToastOn(Overlay.of(context, rootOverlay: true), message);

/// Dùng khi nơi báo nằm ngoài mọi màn, như lúc mở app.
void showToastOn(OverlayState overlay, String message) {
  _current?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _Toast(
      message,
      onDone: () {
        // Đã bị thông báo khác thay thì entry này không còn trong overlay.
        if (_current != entry) return;
        entry.remove();
        _current = null;
      },
    ),
  );
  _current = entry;
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast(this.message, {required this.onDone});

  final String message;
  final VoidCallback onDone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  static const _visibleFor = Duration(seconds: 2);

  late final _fade = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    unawaited(_fade.forward());
    _timer = Timer(
      _visibleFor,
      () => unawaited(_fade.reverse().then((_) => widget.onDone())),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: 45,
    right: 45,
    bottom: 110 + MediaQuery.paddingOf(context).bottom,
    child: IgnorePointer(
      child: FadeTransition(
        opacity: _fade,
        child: Semantics(
          liveRegion: true,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: AppColors.deepTeal,
              border: Border.all(color: AppColors.gold, width: 2),
            ),
            child: Text(
              widget.message,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(
                color: AppColors.textOnDark,
                fontSize: 18,
                decoration: TextDecoration.none,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
