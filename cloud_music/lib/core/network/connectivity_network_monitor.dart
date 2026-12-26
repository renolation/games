import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';

import 'network_monitor.dart';

class ConnectivityNetworkMonitor implements NetworkMonitor {
  ConnectivityNetworkMonitor._(this._connectivity, this._current) {
    _subscription = _connectivity.onConnectivityChanged.listen(
      (results) => _update(_kindOf(results)),
      onError: (Object error) => debugPrint('Connectivity: $error'),
    );
  }

  final Connectivity _connectivity;
  final _changes = StreamController<NetworkKind>.broadcast();
  late final StreamSubscription<List<ConnectivityResult>> _subscription;
  NetworkKind _current;

  static Future<ConnectivityNetworkMonitor> open() async {
    final connectivity = Connectivity();
    NetworkKind kind;
    try {
      kind = _kindOf(await connectivity.checkConnectivity());
    } on Object catch (error) {
      debugPrint('Connectivity unavailable: $error');
      kind = NetworkKind.wifi;
    }
    return ConnectivityNetworkMonitor._(connectivity, kind);
  }

  @override
  NetworkKind get current => _current;

  @override
  Stream<NetworkKind> get changes => _changes.stream;

  void _update(NetworkKind next) {
    if (next == _current) return;
    _current = next;
    _changes.add(next);
  }

  /// VPN đi kèm mạng thật trong danh sách. Chỉ có VPN thì coi là mạng di động,
  /// để không tải nhầm khi người dùng chọn chỉ tải qua Wi-Fi.
  static NetworkKind _kindOf(List<ConnectivityResult> results) {
    if (results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet)) {
      return NetworkKind.wifi;
    }
    if (results.isEmpty || results.contains(ConnectivityResult.none)) {
      return NetworkKind.none;
    }
    return NetworkKind.mobile;
  }

  Future<void> dispose() async {
    await _subscription.cancel();
    await _changes.close();
  }
}
