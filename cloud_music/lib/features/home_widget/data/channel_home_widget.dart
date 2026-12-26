import 'dart:convert';

import 'package:flutter/services.dart';

import '../../library/domain/entities/media_key.dart';
import '../domain/home_widget.dart';

class ChannelHomeWidget implements HomeWidget {
  const ChannelHomeWidget();

  static const channel = MethodChannel('com.renolation.music/home_widget');

  @override
  Future<void> show(HomeWidgetState state) => _send('show', encode(state));

  @override
  Future<void> showProgress(int progress) => _send('progress', progress);

  @override
  Future<void> listen(
    Future<void> Function(HomeWidgetPress press) onPress,
  ) async {
    channel.setMethodCallHandler((call) async {
      final press = pressOf(call.arguments);
      if (press != null) await onPress(press);
    });
    await _send('ready', null);
  }

  /// iOS không có widget, và widget không vẽ được thì nhạc vẫn phải phát.
  Future<void> _send(String method, Object? arguments) async {
    try {
      await channel.invokeMethod<void>(method, arguments);
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  static String encode(HomeWidgetState state) => jsonEncode({
    if (state.song case final song?) ...{
      'title': song.title,
      'artist': song.artist,
      'art': song.artPath ?? '',
      'isPlaying': song.isPlaying,
      'isFavourite': song.isFavourite,
      'isShuffled': song.isShuffled,
      'progress': song.progress,
    },
    'albums': [
      for (final album in state.albums)
        {
          'key': jsonEncode([album.key.accountId, album.key.id]),
          'title': album.title,
          'art': album.artPath ?? '',
        },
    ],
  });

  static HomeWidgetPress? pressOf(Object? arguments) {
    if (arguments is! List || arguments.length != 2) return null;
    final [action, argument] = arguments;
    if (action == 'album' && argument is String) {
      return switch (jsonDecode(argument)) {
        [final String accountId, final String id] => AlbumPress(
          MediaKey(accountId, id),
        ),
        _ => null,
      };
    }
    final button = HomeWidgetButton.values.asNameMap()[action];
    return button == null ? null : ButtonPress(button);
  }
}
