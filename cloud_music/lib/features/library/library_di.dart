import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../favourites/favourites_di.dart';
import '../local_music/local_music_di.dart';
import '../playlists/playlists_di.dart';
import '../sources/sources_di.dart';
import 'data/drift_library_repository.dart';
import 'domain/entities/album.dart';
import 'domain/entities/artist.dart';
import 'domain/entities/media_key.dart';
import 'domain/entities/music_folder.dart';
import 'domain/entities/sync_status.dart';
import 'domain/entities/track.dart';
import 'domain/library_sync.dart';
import 'domain/repositories/library_repository.dart';

final _driftLibraryProvider = Provider<DriftLibraryRepository>(
  (ref) => DriftLibraryRepository(ref.watch(databaseProvider)),
);

final libraryRepositoryProvider = Provider<LibraryRepository>(
  (ref) => ref.watch(_driftLibraryProvider),
);

final libraryWriterProvider = Provider<LibraryWriter>(
  (ref) => ref.watch(_driftLibraryProvider),
);

final librarySyncProvider = Provider<LibrarySync>((ref) {
  final sync = LibrarySync(
    sourceOf: ref.watch(sourceOfProvider),
    writer: ref.watch(libraryWriterProvider),
    syncPlaylists: ref.watch(playlistRepositoryProvider).syncAccount,
    syncFavourites: ref.watch(favouriteRepositoryProvider).syncAccount,
    now: ref.watch(clockProvider),
  );
  ref.onDispose(sync.dispose);
  return sync;
});

/// Trạng thái đồng bộ theo từng nguồn.
final syncStatusProvider =
    NotifierProvider<SyncStatusNotifier, Map<String, SyncStatus>>(
      SyncStatusNotifier.new,
    );

class SyncStatusNotifier extends Notifier<Map<String, SyncStatus>> {
  @override
  Map<String, SyncStatus> build() {
    final sync = ref.watch(librarySyncProvider);
    final subscription = sync.changes.listen((next) => state = next);
    ref.onDispose(subscription.cancel);
    return sync.statuses;
  }

  Future<void> syncAll() => Future.wait([
    for (final account in ref.read(accountsProvider))
      ref.read(librarySyncProvider).sync(account.id),
    ref.read(localMusicProvider.notifier).scan(),
  ]);

  /// Khi mở app: chỉ đồng bộ server đã lâu chưa cập nhật.
  void syncStale() {
    final now = ref.read(clockProvider)();
    for (final account in ref.read(accountsProvider)) {
      if (LibrarySync.isStale(account.lastSyncAt, now)) {
        unawaited(ref.read(librarySyncProvider).sync(account.id));
      }
    }
  }
}

final albumsProvider = StreamProvider<List<Album>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchAlbums(),
);
final recentAlbumsProvider = StreamProvider<List<Album>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchRecentlyAdded(limit: 12),
);
final shelfProvider = StreamProvider<List<Album>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchShelf(limit: 8),
);
final artistsProvider = StreamProvider<List<Artist>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchArtists(),
);
final songsProvider = StreamProvider<List<Track>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchSongs(),
);

/// Các ổ nhớ có nhạc. Null khi chưa đọc xong thư viện.
final volumesProvider = Provider<List<MusicFolder>?>((ref) {
  final songs = ref.watch(songsProvider).value;
  return songs == null ? null : MusicFolder.volumesOf(songs);
});
final folderProvider = Provider.autoDispose.family<MusicFolder?, String>(
  (ref, path) => MusicFolder.find(ref.watch(volumesProvider) ?? const [], path),
);
final songCountsProvider = StreamProvider<Map<String, int>>(
  (ref) => ref.watch(libraryRepositoryProvider).watchSongCounts(),
);
final hasGainProvider = StreamProvider<bool>(
  (ref) => ref.watch(libraryRepositoryProvider).watchHasGain(),
);
final albumProvider = StreamProvider.autoDispose.family<Album?, MediaKey>(
  (ref, key) => ref.watch(libraryRepositoryProvider).watchAlbum(key),
);
final albumTracksProvider = StreamProvider.autoDispose
    .family<List<Track>, MediaKey>(
      (ref, key) => ref.watch(libraryRepositoryProvider).watchAlbumTracks(key),
    );
final artistAlbumsProvider = StreamProvider.autoDispose
    .family<List<Album>, String>(
      (ref, sortKey) =>
          ref.watch(libraryRepositoryProvider).watchArtistAlbums(sortKey),
    );
