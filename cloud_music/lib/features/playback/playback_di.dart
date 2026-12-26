import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/network/network_monitor.dart';
import '../downloads/domain/download_item.dart';
import '../downloads/downloads_di.dart';
import '../library/domain/entities/media_key.dart';
import '../library/domain/entities/track.dart';
import '../library/library_di.dart';
import '../local_music/local_music_di.dart';
import '../settings/settings_di.dart';
import '../playlists/playlists_di.dart';
import '../sound/domain/sound_output.dart';
import '../sound/domain/sound_settings.dart';
import '../sound/sound_di.dart';
import '../sources/sources_di.dart';
import 'data/default_track_resolver.dart';
import 'data/drift_playback_repository.dart';
import 'data/just_audio_engine.dart';
import 'domain/audio_engine.dart';
import 'domain/entities/playback_state.dart';
import 'domain/playback_controller.dart';

final _justAudioProvider = Provider<JustAudioEngine>((ref) {
  final engine = JustAudioEngine(ref.watch(soundCapabilitiesProvider));
  ref.onDispose(engine.dispose);
  return engine;
});

final audioEngineProvider = Provider<AudioEngine>(
  (ref) => ref.watch(_justAudioProvider),
);
final soundOutputProvider = Provider<SoundOutput>(
  (ref) => ref.watch(_justAudioProvider),
);

/// Phát một lần mỗi khi máy không nhận tiếng 24-bit.
final highResolutionRefusedProvider = StreamProvider<int>((ref) {
  var count = 0;
  return ref
      .watch(soundOutputProvider)
      .highResolutionRefusals
      .map((_) => ++count);
});

/// Giữ bộ phát đúng với cài đặt âm thanh và bài đang phát. `bootstrap` theo dõi
/// suốt đời app.
final soundSyncProvider = Provider<void>((ref) {
  final settings = ref.watch(soundProvider);
  final isPlain = !settings.highResolution;
  final filters = ref.watch(equalizerFiltersProvider);
  final gain = ref.watch(currentTrackProvider.select((track) => track?.gain));
  unawaited(
    ref
        .watch(soundOutputProvider)
        .applySound(
          SoundProfile(
            filters: filters,
            preampDb: filters.isEmpty
                ? 0
                : settings.preventClipping
                ? null
                : ref.watch(headphoneProfileProvider)?.preampDb ?? 0,
            boostDb: isPlain ? settings.boostDb : 0,
            volume: settings.evenOut ? volumeForGain(gain) : 1,
            skipSilence: isPlain && settings.skipSilence,
            highResolution: settings.highResolution,
          ),
        ),
  );
});

final playbackControllerProvider = Provider<PlaybackController>((ref) {
  final library = ref.watch(libraryRepositoryProvider);
  final accounts = ref.watch(accountRepositoryProvider);
  final controller = PlaybackController(
    engine: ref.watch(audioEngineProvider),
    resolver: DefaultTrackResolver(
      downloads: ref.watch(downloadRepositoryProvider),
      sourceOf: ref.watch(sourceOfProvider),
      serverOf: accounts.sourceOf,
    ),
    network: ref.watch(networkMonitorProvider),
    repository: DriftPlaybackRepository(
      db: ref.watch(databaseProvider),
      store: ref.watch(keyValueStoreProvider),
      library: library,
    ),
    random: ref.watch(randomProvider),
    now: ref.watch(clockProvider),
    shouldPrepareNext: () => ref.read(settingsProvider).prepareNext,
    onListened: (track, startedAt) {
      final album = track.albumKey;
      if (album != null) {
        unawaited(library.markAlbumPlayed(album, startedAt));
      }
      unawaited(_recordPlay(ref, track.key, startedAt));
    },
  );
  ref
    ..listen(soundProvider.select((s) => s.highResolution), (_, isOn) {
      if (isOn) unawaited(controller.setSpeed(1));
    })
    ..listen(
      settingsProvider.select((s) => s.prepareNext),
      (_, _) => unawaited(controller.refreshNext()),
    )
    ..onDispose(controller.dispose);
  return controller;
});

/// Mất mạng thì không gửi lại sau, nhưng lượt nghe vẫn được đếm trên máy này.
Future<void> _recordPlay(Ref ref, MediaKey key, DateTime startedAt) async {
  final repository = ref.read(autoPlaylistRepositoryProvider);
  final server = ref.read(settingsProvider).sendPlays
      ? ref.read(accountRepositoryProvider).sourceOf(key.accountId)
      : null;
  var isOnServer = false;
  if (server != null) {
    try {
      await server.reportPlayed(key.id, startedAt);
      isOnServer = true;
    } on Object {
      // Không gửi được thì đếm như lượt nghe thường.
    }
  }
  await repository.recordPlay(key, startedAt, isOnServer: isOnServer);
}

final playbackProvider = NotifierProvider<PlaybackNotifier, PlaybackState>(
  PlaybackNotifier.new,
);

class PlaybackNotifier extends Notifier<PlaybackState> {
  @override
  PlaybackState build() {
    final controller = ref.watch(playbackControllerProvider);
    final subscription = controller.states.listen((next) => state = next);
    ref.onDispose(subscription.cancel);
    return controller.state;
  }
}

final playbackPositionProvider =
    NotifierProvider<PlaybackPositionNotifier, PlaybackPosition>(
      PlaybackPositionNotifier.new,
    );

class PlaybackPositionNotifier extends Notifier<PlaybackPosition> {
  @override
  PlaybackPosition build() {
    final controller = ref.watch(playbackControllerProvider);
    final subscription = controller.positions.listen((next) => state = next);
    ref.onDispose(subscription.cancel);
    return controller.position;
  }
}

final currentTrackProvider = Provider<Track?>(
  (ref) => ref.watch(playbackProvider.select((state) => state.track)),
);

final networkProvider = NotifierProvider<NetworkNotifier, NetworkKind>(
  NetworkNotifier.new,
);

class NetworkNotifier extends Notifier<NetworkKind> {
  @override
  NetworkKind build() {
    final monitor = ref.watch(networkMonitorProvider);
    final subscription = monitor.changes.listen((next) => state = next);
    ref.onDispose(subscription.cancel);
    return monitor.current;
  }
}

/// Bài này có phát được ngay bây giờ không: nằm sẵn trong máy, đã
/// tải, hoặc đang có mạng.
final isPlayableProvider = Provider.autoDispose.family<bool, Track>(
  (ref, track) =>
      track.key.isLocal ||
      ref.watch(networkProvider) != NetworkKind.none ||
      ref.watch(downloadStatusProvider(track.key)) == DownloadStatus.done,
);
