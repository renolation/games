import 'package:flutter/services.dart';

import '../domain/profile_file_picker.dart';

/// Hộp chọn file của Android, xem `FilePickerPlugin.kt`.
class ChannelProfileFilePicker implements ProfileFilePicker {
  const ChannelProfileFilePicker();

  static const _channel = MethodChannel('com.renolation.music/file_picker');

  @override
  Future<({String name, Uint8List bytes})?> pick() async {
    final answer = await _channel.invokeMapMethod<String, Object?>('pickText');
    return switch (answer) {
      {'name': final String name, 'bytes': final Uint8List bytes} => (
        name: name,
        bytes: bytes,
      ),
      _ => null,
    };
  }
}
