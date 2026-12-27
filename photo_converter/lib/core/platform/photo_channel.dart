import 'package:flutter/services.dart';

/// Calls to the Kotlin side, which owns everything that touches files.
class PhotoChannel {
  PhotoChannel([this._channel = const MethodChannel('photo_converter/photos')]);

  final MethodChannel _channel;

  void onStopRequested(void Function() action) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'stopRequested') action();
    });
  }

  Future<T?> call<T>(String method, [Map<String, Object?>? arguments]) =>
      _channel.invokeMethod<T>(method, arguments);

  Future<Map<String, Object?>?> map(
    String method, [
    Map<String, Object?>? arguments,
  ]) => _channel.invokeMapMethod<String, Object?>(method, arguments);

  Future<List<Map<String, Object?>>?> rowsOrNull(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    final rows = await _channel.invokeListMethod<Map<Object?, Object?>>(
      method,
      arguments,
    );
    return rows?.map((row) => row.cast<String, Object?>()).toList();
  }

  Future<List<String>> strings(
    String method, [
    Map<String, Object?>? arguments,
  ]) async => await _channel.invokeListMethod<String>(method, arguments) ?? [];
}
