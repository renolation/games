import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final navigatorKeyProvider = Provider<GlobalKey<NavigatorState>>(
  (ref) => GlobalKey<NavigatorState>(),
);

final routeWatcherProvider = Provider<RouteWatcher>((ref) => RouteWatcher());

/// Nhớ chồng màn đang mở, để biết người chơi có đang đứng ở màn chính không.
class RouteWatcher extends NavigatorObserver {
  final _stack = <Route<dynamic>>[];

  /// Gọi mỗi khi chồng màn đổi.
  VoidCallback? onChanged;

  bool isShowing(String name) =>
      _stack.any((route) => route.settings.name == name);

  String? get topName => _stack.lastOrNull?.settings.name;

  /// Chỉ có màn chính, không cửa sổ hay màn nào chồng lên.
  bool get isAtHome => _stack.length == 1;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _change(() => _stack.add(route));

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _change(() => _stack.remove(route));

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _change(() => _stack.remove(route));

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = _stack.indexWhere((route) => route == oldRoute);
    if (newRoute == null) return;
    _change(() => index < 0 ? _stack.add(newRoute) : _stack[index] = newRoute);
  }

  void _change(VoidCallback change) {
    change();
    onChanged?.call();
  }
}
