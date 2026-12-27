import 'dart:async';

import 'package:flutter/services.dart';

import '../../../core/app_strings.dart';
import '../../../core/platform/photo_channel.dart';
import '../domain/repositories/photo_converter.dart';

/// Foreground service with a progress notification.
class AndroidBackgroundWork implements BackgroundWork {
  AndroidBackgroundWork(this._channel) {
    _channel.onStopRequested(() => _stops.add(null));
  }

  /// Small batches are over before a notification is of any use.
  static const _askToNotifyFrom = 6;

  final PhotoChannel _channel;
  final _stops = StreamController<void>.broadcast();

  @override
  Stream<void> get stopRequests => _stops.stream;

  @override
  Future<bool> start({required int total}) async {
    try {
      return await _channel.call<bool>('startService', {
            'title': AppStrings.notificationProgress(0, total),
            'channelName': AppStrings.notificationChannel,
            'stopLabel': AppStrings.stop,
            'total': total,
            'askToNotify': total >= _askToNotifyFrom,
          }) ??
          false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<void> progress(int done, int total) =>
      _channel.call<void>('serviceProgress', {
        'title': AppStrings.notificationProgress(done, total),
        'stopLabel': AppStrings.stop,
        'done': done,
        'total': total,
      });

  @override
  Future<void> stop() => _channel.call<void>('stopService');
}
