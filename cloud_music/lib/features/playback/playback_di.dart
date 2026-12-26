import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/network/network_monitor.dart';
import '../downloads/domain/download_item.dart';
import '../downloads/downloads_di.dart';
import '../library/domain/entities/track.dart';
import '../library/library_di.dart';
import '../local_music/local_music_di.dart';
import '../settings/settings_di.dart';
import '../sources/sources_di.dart';
import 'data/default_track_resolver.dart';
import 'data/drift_playback_repository.dart';
import 'data/just_audio_engine.dart';
import 'domain/audio_engine.dart';
import 'domain/entities/playback_state.dart';
import 'domain/playback_controller.dart';

final audioEngineProvider = Provider<AudioEngine>((ref) {
  final engine = JustAudioEngine();
  ref.onDispose(engine.dispose);
  return engine;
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
      if (ref.read(settingsProvider).sendPlays) {
        // Mất mạng thì bỏ lượt này: số lượt nghe không đáng để giữ lại gửi sau.
        unawaited(
          accounts
              .sourceOf(track.key.accountId)
              ?.reportPlayed(track.key.id, startedAt)
              .catchError((Object _) {}),
        );
      }
    },
  );
  ref
    ..listen(
      settingsProvider.select((s) => s.prepareNext),
      (_, _) => unawaited(controller.refreshNext()),
    )
    ..onDispose(controller.dispose);
  return controller;
});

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
