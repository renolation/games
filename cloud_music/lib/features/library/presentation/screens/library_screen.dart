import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/messages.dart';
import '../../../../shared/track_actions.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/choice_chips.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../local_music/local_music_di.dart';
import '../../../local_music/presentation/widgets/local_music_intro.dart';
import '../../../playback/playback_di.dart';
import '../../../playlists/playlists_di.dart';
import '../../../sources/sources_di.dart';
import '../../domain/entities/media_key.dart';
import '../../library_di.dart';
import '../widgets/albums_view.dart';
import '../widgets/artists_view.dart';
import '../widgets/folders_view.dart';
import '../widgets/playlists_view.dart';
import '../widgets/songs_view.dart';

enum LibrarySection {
  albums(AppStrings.albums),
  artists(AppStrings.artists),
  playlists(AppStrings.playlists),
  songs(AppStrings.songs),

  /// Nút tròn ở cuối hàng, không phải nút chữ.
  folders(AppStrings.browseFolders);

  const LibrarySection(this.label);

  final String label;

  static const chips = [albums, artists, playlists, songs];
}

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  LibrarySection _section = LibrarySection.albums;

  @override
  Widget build(BuildContext context) {
    // Chỉ nhạc trong máy có thư mục.
    final hasFolders = ref.watch(
      volumesProvider.select((volumes) => volumes?.isNotEmpty ?? false),
    );
    if (_section == LibrarySection.folders && !hasFolders) {
      _section = LibrarySection.albums;
    }
    final isPlaylists = _section == LibrarySection.playlists;
    final counts = ref.watch(songCountsProvider).value;
    final songs = (counts ?? const {}).values.fold(0, (sum, n) => sum + n);
    final local = ref.watch(localMusicProvider);
    final sync = ref.watch(syncStatusProvider);
    final running = sync.values.where((s) => s.isRunning);
    final accounts = ref.watch(accountsProvider);
    if (accounts.isEmpty) {
      final intro = LocalMusicIntro.of(
        local,
        songs: counts == null ? null : songs,
        status: sync[MediaKey.localAccountId],
      );
      if (intro != null) return intro;
    }
    final playlists = ref.watch(playlistsProvider).value ?? const [];

    final subtitle = running.isNotEmpty
        ? (accounts.isEmpty ? AppStrings.scanning : AppStrings.syncing)(
            running.fold(0, (sum, s) => sum + s.songs),
          )
        : isPlaylists
        ? AppStrings.playlistCount(playlists.length)
        : AppStrings.librarySummary(
            songs,
            servers: accounts.length,
            hasPhone: local.isEnabled,
          );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenHeader(
              title: AppStrings.library,
              subtitle: subtitle,
              actions: [
                if (isPlaylists)
                  RoundButton(
                    icon: Icons.add_rounded,
                    label: AppStrings.newPlaylist,
                    onPressed: () => unawaited(createPlaylist(context)),
                  )
                else
                  RoundButton(
                    icon: Icons.shuffle_rounded,
                    label: AppStrings.shuffleAll,
                    onPressed: songs == 0 ? null : _shuffleAll,
                  ),
              ],
            ),
            ChoiceChips(
              values: LibrarySection.chips,
              labelOf: (section) => section.label,
              selected: _section,
              onSelected: _select,
              trailing: hasFolders
                  ? _FolderButton(
                      isSelected: _section == LibrarySection.folders,
                      onPressed: () => _select(LibrarySection.folders),
                    )
                  : null,
            ),
            Expanded(
              child: RefreshIndicator(
                color: context.colors.accent,
                backgroundColor: context.colors.surface,
                onRefresh: _refresh,
                child: songs == 0 && !isPlaylists
                    ? _EmptyLibrary(
                        isSyncing: running.isNotEmpty,
                        onSync: _refresh,
                      )
                    : switch (_section) {
                        LibrarySection.albums => const AlbumsView(),
                        LibrarySection.artists => const ArtistsView(),
                        LibrarySection.playlists => const PlaylistsView(),
                        LibrarySection.songs => const SongsView(),
                        LibrarySection.folders => const FoldersView(),
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _select(LibrarySection section) => setState(() => _section = section);

  Future<void> _refresh() async {
    await ref.read(syncStatusProvider.notifier).syncAll();
    if (!mounted) return;
    final error = ref
        .read(syncStatusProvider)
        .values
        .map((s) => s.error)
        .nonNulls
        .firstOrNull;
    if (error != null) showMessage(context, errorText(error));
  }

  Future<void> _shuffleAll() async {
    // Không đọc songsProvider.future: Riverpod tạm dừng provider không ai theo
    // dõi, nên lời gọi đó sẽ chờ mãi.
    final songs = await ref.read(libraryRepositoryProvider).watchSongs().first;
    await ref
        .read(playbackControllerProvider)
        .playTracks(songs, label: AppStrings.library, shuffle: true);
  }
}

class _FolderButton extends StatelessWidget {
  const _FolderButton({required this.isSelected, required this.onPressed});

  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      selected: isSelected,
      child: IconButton(
        onPressed: onPressed,
        tooltip: AppStrings.browseFolders,
        style: IconButton.styleFrom(
          backgroundColor: isSelected ? colors.text : colors.surfaceMuted,
          foregroundColor: isSelected ? colors.background : colors.text,
          fixedSize: const Size.square(44),
        ),
        icon: const Icon(Icons.folder_outlined, size: 20),
      ),
    );
  }
}

class _EmptyLibrary extends StatelessWidget {
  const _EmptyLibrary({required this.isSyncing, required this.onSync});

  final bool isSyncing;
  final VoidCallback onSync;

  @override
  Widget build(BuildContext context) => isSyncing
      ? const LoadingView()
      : MessageView(
          title: AppStrings.emptyLibraryTitle,
          body: AppStrings.emptyLibraryBody,
          actionLabel: AppStrings.syncNow,
          onAction: onSync,
        );
}
