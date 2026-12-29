import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/game_audio.dart';
import '../core_di.dart';

/// Vùng bấm chung của game: nhún nhẹ khi nhấn, có tiếng, có nhãn cho trình đọc
/// màn hình. Mọi thứ bấm được đều dùng widget này.
class GameTap extends ConsumerStatefulWidget {
  const GameTap({
    required this.onTap,
    required this.child,
    this.label,
    this.selected,
    super.key,
  });

  /// Null thì không bấm được.
  final VoidCallback? onTap;

  /// Bắt buộc khi [child] không có chữ. Có nhãn thì chữ bên trong không được
  /// đọc lại lần nữa.
  final String? label;

  /// Dùng cho thẻ và tab; null khi là nút thường.
  final bool? selected;

  final Widget child;

  @override
  ConsumerState<GameTap> createState() => _GameTapState();
}

class _GameTapState extends ConsumerState<GameTap> {
  bool _isPressed = false;

  void _setPressed(bool value) {
    if (_isPressed != value) setState(() => _isPressed = value);
  }

  void _handleTap() {
    ref.read(gameAudioProvider).play(SoundEffect.tap);
    widget.onTap?.call();
  }

  @override
  Widget build(BuildContext context) {
    final isEnabled = widget.onTap != null;
    return Semantics(
      container: true,
      button: true,
      enabled: isEnabled,
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: widget.label != null,
      onTap: isEnabled ? _handleTap : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTap: isEnabled ? _handleTap : null,
        onTapDown: isEnabled ? (_) => _setPressed(true) : null,
        onTapUp: isEnabled ? (_) => _setPressed(false) : null,
        onTapCancel: isEnabled ? () => _setPressed(false) : null,
        child: AnimatedScale(
          scale: _isPressed ? 0.95 : 1,
          duration: const Duration(milliseconds: 70),
          child: widget.child,
        ),
      ),
    );
  }
}
