import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/messages.dart';
import '../../../../shared/track_actions.dart';
import '../../../../shared/widgets/buttons.dart';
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
import '../widgets/playlists_view.dart';
import '../widgets/songs_view.dart';

enum LibrarySection {
  albums(AppStrings.albums),
  artists(AppStrings.artists),
  playlists(AppStrings.playlists),
  songs(AppStrings.songs);

  const LibrarySection(this.label);

  final String label;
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
            _SectionChips(
              selected: _section,
              onSelected: (section) => setState(() => _section = section),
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
                      },
              ),
            ),
          ],
        ),
      ),
    );
  }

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

class _SectionChips extends StatelessWidget {
  const _SectionChips({required this.selected, required this.onSelected});

  final LibrarySection selected;
  final ValueChanged<LibrarySection> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: screenPadding),
      child: Row(
        spacing: 8,
        children: [
          for (final section in LibrarySection.values)
            Semantics(
              selected: section == selected,
              child: TextButton(
                onPressed: () => onSelected(section),
                style: TextButton.styleFrom(
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  backgroundColor: section == selected
                      ? colors.text
                      : colors.surfaceMuted,
                  foregroundColor: section == selected
                      ? colors.background
                      : colors.text,
                ),
                child: Text(section.label),
              ),
            ),
        ],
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
