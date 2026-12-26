import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../library/domain/entities/media_key.dart';
import '../library/domain/entities/track.dart';
import '../sources/sources_di.dart';
import 'data/drift_playlist_repository.dart';
import 'data/drift_auto_playlist_repository.dart';
import 'domain/entities/auto_playlist.dart';
import 'domain/entities/playlist.dart';
import 'domain/repositories/auto_playlist_repository.dart';
import 'domain/repositories/playlist_repository.dart';

final playlistRepositoryProvider = Provider<PlaylistRepository>(
  (ref) => DriftPlaylistRepository(
    db: ref.watch(databaseProvider),
    sourceOf: ref.watch(accountRepositoryProvider).sourceOf,
  ),
);

final autoPlaylistRepositoryProvider = Provider<AutoPlaylistRepository>(
  (ref) => DriftAutoPlaylistRepository(ref.watch(databaseProvider)),
);

/// Mốc "30 ngày" và "6 tháng" tính từ lúc mở màn.
final autoPlaylistProvider = StreamProvider.autoDispose
    .family<List<Track>, AutoPlaylist>(
      (ref, list) => ref
          .watch(autoPlaylistRepositoryProvider)
          .watch(list, now: ref.watch(clockProvider)()),
    );
final favouriteCountProvider = StreamProvider.autoDispose<int>(
  (ref) => ref.watch(autoPlaylistRepositoryProvider).watchFavouriteCount(),
);

final playlistsProvider = StreamProvider<List<Playlist>>(
  (ref) => ref.watch(playlistRepositoryProvider).watchAll(),
);
final playlistProvider = StreamProvider.autoDispose.family<Playlist?, MediaKey>(
  (ref, key) => ref.watch(playlistRepositoryProvider).watch(key),
);
final playlistEntriesProvider = StreamProvider.autoDispose
    .family<List<PlaylistEntry>, MediaKey>(
      (ref, key) => ref.watch(playlistRepositoryProvider).watchEntries(key),
    );
