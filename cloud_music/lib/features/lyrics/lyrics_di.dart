import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/network/network_monitor.dart';
import '../library/domain/entities/track.dart';
import '../local_music/domain/local_lyrics.dart';
import '../local_music/local_music_di.dart';
import '../sources/sources_di.dart';
import 'data/drift_lyrics_repository.dart';
import 'domain/entities/lyrics.dart';
import 'domain/lyrics_repository.dart';

final lyricsRepositoryProvider = Provider<LyricsRepository>(
  (ref) => DriftLyricsRepository(
    db: ref.watch(databaseProvider),
    sourceOf: ref.watch(accountRepositoryProvider).sourceOf,
    now: ref.watch(clockProvider),
    localLyrics: LocalLyrics(ref.watch(localMusicDeviceProvider)).of,
  ),
);

/// Null là bài không có lời.
final lyricsProvider = FutureProvider.autoDispose.family<Lyrics?, Track>((
  ref,
  track,
) async {
  var hasFailed = false;
  // Đang báo lỗi mà có mạng lại thì tự thử, không bắt người dùng bấm.
  final subscription = ref.watch(networkMonitorProvider).changes.listen((kind) {
    if (hasFailed && kind != NetworkKind.none) ref.invalidateSelf();
  });
  ref.onDispose(subscription.cancel);
  try {
    return await ref.watch(lyricsRepositoryProvider).of(track);
  } on Object {
    hasFailed = true;
    rethrow;
  }
});
