import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/network/network_monitor.dart';
import '../../core/storage/key_value_store.dart';
import '../library/domain/entities/track.dart';
import '../local_music/domain/local_lyrics.dart';
import '../local_music/local_music_di.dart';
import '../sources/sources_di.dart';
import 'data/drift_lyrics_repository.dart';
import 'data/lrclib_lyrics.dart';
import 'data/lyrics_cache.dart';
import 'domain/entities/lyrics.dart';
import 'domain/lyrics_repository.dart';
import 'domain/lyrics_settings.dart';
import 'domain/online_lyrics.dart';

final lyricsSettingsProvider =
    NotifierProvider<LyricsSettingsNotifier, LyricsSettings>(
      LyricsSettingsNotifier.new,
    );

class LyricsSettingsNotifier extends Notifier<LyricsSettings> {
  static const _embedded = 'lyrics.embedded';
  static const _sidecar = 'lyrics.sidecar';
  static const _online = 'lyrics.online';

  @override
  LyricsSettings build() {
    final store = ref.watch(keyValueStoreProvider);
    const defaults = LyricsSettings();
    return LyricsSettings(
      embedded: store.readBool(_embedded, fallback: defaults.embedded),
      sidecar: store.readBool(_sidecar, fallback: defaults.sidecar),
      online: store.readBool(_online, fallback: defaults.online),
    );
  }

  void setEmbedded({required bool enabled}) {
    state = state.copyWith(embedded: enabled);
    ref.read(keyValueStoreProvider).write(_embedded, enabled);
  }

  void setSidecar({required bool enabled}) {
    state = state.copyWith(sidecar: enabled);
    ref.read(keyValueStoreProvider).write(_sidecar, enabled);
  }

  void setOnline({required bool enabled}) {
    state = state.copyWith(online: enabled);
    ref.read(keyValueStoreProvider).write(_online, enabled);
  }
}

final lyricsRepositoryProvider = Provider<LyricsRepository>((ref) {
  final (:embedded, :sidecar) = ref.watch(
    lyricsSettingsProvider.select(
      (s) => (embedded: s.embedded, sidecar: s.sidecar),
    ),
  );
  return DriftLyricsRepository(
    db: ref.watch(databaseProvider),
    sourceOf: ref.watch(accountRepositoryProvider).sourceOf,
    now: ref.watch(clockProvider),
    localLyrics: LocalLyrics(
      ref.watch(localMusicDeviceProvider),
      embedded: embedded,
      sidecar: sidecar,
    ).of,
  );
});

final onlineLyricsProvider = Provider<OnlineLyrics>(
  (ref) => LrclibLyrics(
    http: ref.watch(httpClientProvider),
    cache: LyricsCache(ref.watch(databaseProvider)),
    store: ref.watch(keyValueStoreProvider),
    random: ref.watch(randomProvider),
    now: ref.watch(clockProvider),
  ),
);

/// Null là bài không có lời. Chỉ màn lời theo dõi provider này, nên LRCLIB chỉ
/// được hỏi về bài mà người dùng mở lời.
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
  final online = ref.watch(lyricsSettingsProvider.select((s) => s.online))
      ? ref.watch(onlineLyricsProvider)
      : null;
  try {
    final own = await ref.watch(lyricsRepositoryProvider).of(track);
    if (own != null || online == null) return own;
    return await online.find(track, isWanted: () => ref.mounted);
  } on Object {
    hasFailed = true;
    rethrow;
  }
});
