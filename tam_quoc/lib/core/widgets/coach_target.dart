import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Các nút đang có trên màn mà hướng dẫn chỉ vào được, theo tên.
class CoachTargets {
  final _states = <String, List<_CoachTargetState>>{};

  /// Khung của nút trong hệ tọa độ của [ancestor]; null khi nút chưa hiện hoặc
  /// đang bị màn khác che.
  Rect? rectOf(String name, RenderObject ancestor) {
    for (final state
        in _states[name]?.reversed ?? const <_CoachTargetState>[]) {
      final box = state.context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      if (!(state._route?.isCurrent ?? true)) continue;
      return MatrixUtils.transformRect(
        box.getTransformTo(ancestor),
        Offset.zero & box.size,
      );
    }
    return null;
  }

  void _add(String name, _CoachTargetState state) =>
      (_states[name] ??= []).add(state);

  void _remove(String name, _CoachTargetState state) =>
      _states[name]?.remove(state);
}

final coachTargetsProvider = Provider<CoachTargets>((ref) => CoachTargets());

/// Đặt tên cho một nút để hướng dẫn tìm được, không cần tọa độ cứng.
class CoachTarget extends ConsumerStatefulWidget {
  const CoachTarget(this.name, {required this.child, super.key});

  final String name;
  final Widget child;

  @override
  ConsumerState<CoachTarget> createState() => _CoachTargetState();
}

class _CoachTargetState extends ConsumerState<CoachTarget> {
  late final CoachTargets _targets = ref.read(coachTargetsProvider);

  @override
  void initState() {
    super.initState();
    _targets._add(widget.name, this);
  }

  ModalRoute<void>? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  @override
  void didUpdateWidget(CoachTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.name == widget.name) return;
    _targets
      .._remove(oldWidget.name, this)
      .._add(widget.name, this);
  }

  @override
  void dispose() {
    _targets._remove(widget.name, this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Hướng dẫn đang giải thích giữa trận; màn trận dừng hình cho tới khi xong.
final coachHoldProvider = NotifierProvider<CoachHold, bool>(CoachHold.new);

class CoachHold extends Notifier<bool> {
  @override
  bool build() => false;

  void set({required bool isHeld}) => state = isHeld;
}
