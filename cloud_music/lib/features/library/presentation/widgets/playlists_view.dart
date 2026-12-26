import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/cover_art.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../playlists/domain/entities/playlist.dart';
import '../../../playlists/playlists_di.dart';
import '../../../playlists/presentation/widgets/auto_playlist_grid.dart';
import '../../../sources/sources_di.dart';

class PlaylistsView extends ConsumerWidget {
  const PlaylistsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistsProvider).value;
    if (playlists == null) return const LoadingView();
    return CustomScrollView(
      key: const PageStorageKey('playlists'),
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        const SliverToBoxAdapter(
          child: SectionTitle(AppStrings.madeFromLibrary),
        ),
        const SliverToBoxAdapter(child: AutoPlaylistGrid()),
        const SliverToBoxAdapter(child: SectionTitle(AppStrings.yourPlaylists)),
        if (playlists.isEmpty)
          const SliverToBoxAdapter(
            child: MessageView(body: AppStrings.emptyPlaylists),
          ),
        SliverList.builder(
          itemCount: playlists.length,
          itemBuilder: (context, index) => _PlaylistRow(playlists[index]),
        ),
        const SliverToBoxAdapter(child: SizedBox(height: 10)),
      ],
    );
  }
}

class _PlaylistRow extends ConsumerWidget {
  const _PlaylistRow(this.playlist);

  final Playlist playlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) => InkWell(
    onTap: () => unawaited(
      Navigator.of(context)
          .pushNamed(AppRoutes.playlist, arguments: playlist.key),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: screenPadding,
        vertical: 7,
      ),
      child: Row(
        children: [
          MosaicCover(playlist.covers, dimension: 64),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  playlist.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  [
                    AppStrings.songCount(playlist.songCount),
                    formatLength(playlist.duration),
                    if (playlist.readOnly) AppStrings.readOnly,
                    // Chỉ một nguồn thì không cần nói.
                    if (playlist.key.isLocal &&
                        ref.watch(accountsProvider).isNotEmpty)
                      AppStrings.thisPhone,
                  ].join(', '),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
