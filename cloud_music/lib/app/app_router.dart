import 'package:material_ui/material_ui.dart';

import '../core/constants/app_routes.dart';
import '../features/downloads/presentation/screens/downloads_screen.dart';
import '../features/library/domain/entities/artist.dart';
import '../features/library/domain/entities/media_key.dart';
import '../features/library/presentation/screens/album_screen.dart';
import '../features/library/presentation/screens/artist_screen.dart';
import '../features/library/presentation/screens/folder_screen.dart';
import '../features/library/presentation/screens/library_screen.dart';
import '../features/library/presentation/screens/search_screen.dart';
import '../features/lyrics/presentation/screens/lyrics_sources_screen.dart';
import '../features/playback/presentation/screens/lyrics_screen.dart';
import '../features/playback/presentation/screens/player_screen.dart';
import '../features/playback/presentation/screens/queue_screen.dart';
import '../features/playlists/domain/entities/auto_playlist.dart';
import '../features/playlists/domain/entities/playlist.dart';
import '../features/playlists/presentation/screens/auto_playlist_screen.dart';
import '../features/playlists/presentation/screens/playlist_screen.dart';
import '../features/playlists/presentation/screens/select_songs_screen.dart';
import '../features/settings/presentation/screens/privacy_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/sound/presentation/screens/headphone_profiles_screen.dart';
import '../features/sound/presentation/screens/sound_screen.dart';
import '../features/sources/presentation/screens/connect_screen.dart';
import '../features/sources/presentation/screens/sources_screen.dart';
import '../shared/tab_navigation.dart';
import 'shell.dart';

/// Màn che cả thanh điều hướng.
Route<void> onGenerateRootRoute(RouteSettings settings) {
  final screen = switch (settings.name) {
    AppRoutes.connect => const ConnectScreen(),
    AppRoutes.player => const PlayerScreen(),
    AppRoutes.queue => const QueueScreen(),
    AppRoutes.lyrics => const LyricsScreen(),
    AppRoutes.selectSongs => SelectSongsScreen(settings.arguments! as Playlist),
    AppRoutes.settings => const SettingsScreen(),
    AppRoutes.sound => const SoundScreen(),
    AppRoutes.headphoneProfiles => const HeadphoneProfilesScreen(),
    AppRoutes.lyricsSources => const LyricsSourcesScreen(),
    AppRoutes.privacy => const PrivacyScreen(),
    _ => const Shell(),
  };
  // Đang phát, lời và hàng đợi là một chỗ: chuyển qua lại chỉ mờ dần.
  if (settings.name == AppRoutes.queue || settings.name == AppRoutes.lyrics) {
    return PageRouteBuilder<void>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 220),
      reverseTransitionDuration: const Duration(milliseconds: 180),
      pageBuilder: (_, _, _) => screen,
      transitionsBuilder: (context, animation, _, child) =>
          MediaQuery.disableAnimationsOf(context)
          ? child
          : FadeTransition(opacity: animation, child: child),
    );
  }
  return MaterialPageRoute<void>(
    settings: settings,
    fullscreenDialog: settings.name == AppRoutes.player,
    builder: (_) => screen,
  );
}

/// Màn nằm trong một tab, vẫn thấy thanh phát nhỏ.
Route<void> onGenerateTabRoute(AppTab tab, RouteSettings settings) {
  final screen = switch (settings.name) {
    AppRoutes.album => AlbumScreen(settings.arguments! as MediaKey),
    AppRoutes.artist => ArtistScreen(settings.arguments! as Artist),
    AppRoutes.folder => FolderScreen(settings.arguments! as String),
    AppRoutes.playlist => PlaylistScreen(settings.arguments! as MediaKey),
    AppRoutes.autoPlaylist => AutoPlaylistScreen(
      settings.arguments! as AutoPlaylist,
    ),
    _ => switch (tab) {
      AppTab.library => const LibraryScreen(),
      AppTab.search => const SearchScreen(),
      AppTab.downloads => const DownloadsScreen(),
      AppTab.sources => const SourcesScreen(),
    },
  };
  return MaterialPageRoute<void>(settings: settings, builder: (_) => screen);
}
