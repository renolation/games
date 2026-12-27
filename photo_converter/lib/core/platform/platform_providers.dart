import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'photo_channel.dart';

final photoChannelProvider = Provider<PhotoChannel>((ref) => PhotoChannel());

/// Replaced in `main`, once the preferences are read.
final preferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override preferencesProvider'),
);

/// Replaced in tests.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Opens a page in another app. Answers false when no app can show it.
typedef LinkOpener = Future<bool> Function(String link);

final linkOpenerProvider = Provider<LinkOpener>((ref) {
  final channel = ref.watch(photoChannelProvider);
  return (link) async {
    try {
      return await channel.call<bool>('openLink', {'link': link}) ?? false;
    } on PlatformException {
      return false;
    }
  };
});

/// Reads a small picture of a photo. Null when the phone cannot draw it.
typedef ThumbnailLoader = Future<Uint8List?> Function(String uri, int pixels);

final thumbnailLoaderProvider = Provider<ThumbnailLoader>((ref) {
  final channel = ref.watch(photoChannelProvider);
  return (uri, pixels) async {
    try {
      return await channel.call<Uint8List>('thumbnail', {
        'uri': uri,
        'pixels': pixels,
      });
    } on PlatformException {
      return null;
    }
  };
});

/// Small picture of a photo, by address and size in pixels.
final thumbnailProvider = FutureProvider.autoDispose
    .family<Uint8List?, (String, int)>(
      (ref, key) => ref.watch(thumbnailLoaderProvider)(key.$1, key.$2),
      // A photo without a picture will not get one by asking again.
      retry: (_, _) => null,
    );
