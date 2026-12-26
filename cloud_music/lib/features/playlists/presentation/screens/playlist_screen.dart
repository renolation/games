import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/messages.dart';
import '../../../../shared/track_actions.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/cover_art.dart';
import '../../../../shared/widgets/cover_tint.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../../shared/widgets/track_row.dart';
import '../../../downloads/domain/download_item.dart';
import '../../../downloads/downloads_di.dart';
import '../../../library/domain/entities/media_key.dart';
import '../../../local_music/local_music_di.dart';
import '../../../playback/playback_di.dart';
import '../../domain/entities/playlist.dart';
import '../../playlists_di.dart';

class PlaylistScreen extends ConsumerWidget {
  const PlaylistScreen(this.playlistKey, {super.key});

  final MediaKey playlistKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlist = ref.watch(playlistProvider(playlistKey));
    final entries =
        ref.watch(playlistEntriesProvider(playlistKey)).value ?? const [];
    return Scaffold(
      body: switch (playlist) {
        AsyncData(:final value?) => CoverTint(
          cover: value.covers.firstOrNull,
          child: _PlaylistBody(value, entries),
        ),
        AsyncData() || AsyncError() => const SafeArea(
          child: Column(
            children: [
              DetailTopBar(),
              Expanded(child: MessageView(body: AppStrings.errorNotFound)),
            ],
          ),
        ),
        _ => const LoadingView(),
      },
    );
  }
}

class _PlaylistBody extends ConsumerWidget {
  const _PlaylistBody(this.playlist, this.entries);

  final Playlist playlist;
  final List<PlaylistEntry> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.read(playbackControllerProvider);
    final repository = ref.read(playlistRepositoryProvider);
    final text = Theme.of(context).textTheme;
    final tracks = [for (final entry in entries) entry.track];
    final isPhoneOff =
        playlist.key.isLocal &&
        !ref.watch(localMusicProvider.select((s) => s.isEnabled));
    final statuses = ref.watch(downloadStatusesProvider);
    final isDownloaded =
        tracks.isNotEmpty &&
        tracks.every((t) => statuses[t.key] == DownloadStatus.done);
    return SafeArea(
      bottom: false,
      child: RefreshIndicator(
        onRefresh: () =>
            runWithMessage(context, () => repository.refresh(playlist.key)),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: DetailTopBar(
                trailing: IconButton(
                  onPressed: () => _openMenu(context, ref),
                  tooltip: AppStrings.more,
                  icon: const Icon(Icons.more_horiz_rounded),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  screenPadding,
                  6,
                  screenPadding,
                  14,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    MosaicCover(playlist.covers, dimension: 116),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            playlist.name,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: text.headlineMedium?.copyWith(
                              fontSize: playlist.name.length > 24 ? 21 : null,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${AppStrings.songCount(playlist.songCount)}, '
                            '${formatLength(playlist.duration)}',
                            style: text.bodyMedium,
                          ),
                          if (isDownloaded || playlist.readOnly)
                            Text(
                              [
                                if (isDownloaded) AppStrings.downloaded,
                                if (playlist.readOnly) AppStrings.readOnly,
                              ].join(', '),
                              style: text.bodyMedium,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(screenPadding, 0, 14, 8),
                child: Row(
                  children: [
                    if (!playlist.readOnly && !isPhoneOff) ...[
                      SoftButton(
                        icon: Icons.add_rounded,
                        label: AppStrings.addSongs,
                        onPressed: () => _addSongs(context),
                      ),
                      const SizedBox(width: 6),
                    ],
                    IconButton(
                      onPressed: tracks.isEmpty
                          ? null
                          : () => unawaited(
                              player.playTracks(
                                tracks,
                                label: playlist.name,
                                shuffle: true,
                              ),
                            ),
                      tooltip: AppStrings.shuffle,
                      icon: const Icon(Icons.shuffle_rounded),
                    ),
                    const Spacer(),
                    RoundButton(
                      icon: Icons.play_arrow_rounded,
                      iconSize: 34,
                      dimension: 56,
                      label: AppStrings.play,
                      onPressed: tracks.isEmpty
                          ? null
                          : () => unawaited(
                              player.playTracks(tracks, label: playlist.name),
                            ),
                    ),
                  ],
                ),
              ),
            ),
            if (entries.isEmpty)
              SliverToBoxAdapter(
                child: MessageView(
                  body: isPhoneOff
                      ? AppStrings.phonePlaylistOff
                      : AppStrings.emptyPlaylist,
                ),
              ),
            SliverList.builder(
              itemCount: entries.length,
              itemBuilder: (context, index) {
                final entry = entries[index];
                return TrackRow(
                  track: entry.track,
                  onPlay: () => unawaited(
                    player.playTracks(
                      tracks,
                      label: playlist.name,
                      startAt: index,
                    ),
                  ),
                  extraActions: [
                    if (!playlist.readOnly)
                      TrackAction(
                        icon: Icons.playlist_remove_rounded,
                        label: AppStrings.removeFromPlaylist,
                        onSelected: () => unawaited(
                          runWithMessage(
                            context,
                            () => repository.removeEntry(playlist.key, entry),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ),
      ),
    );
  }

  void _addSongs(BuildContext context) => unawaited(
    Navigator.of(
      context,
      rootNavigator: true,
    ).pushNamed(AppRoutes.selectSongs, arguments: playlist),
  );

  void _openMenu(BuildContext context, WidgetRef ref) {
    final repository = ref.read(playlistRepositoryProvider);
    final downloads = ref.read(downloadRepositoryProvider);
    final statuses = ref.read(downloadStatusesProvider);
    final tracks = [for (final entry in entries) entry.track];
    showActions(context, [
      if (!playlist.key.isLocal && tracks.any((t) => statuses[t.key] == null))
        TrackAction(
          icon: Icons.download_rounded,
          label: AppStrings.download,
          onSelected: () => unawaited(downloads.add(tracks)),
        ),
      if (tracks.any((t) => statuses[t.key] != null))
        TrackAction(
          icon: Icons.delete_outline_rounded,
          label: AppStrings.removeDownload,
          onSelected: () => unawaited(
            downloads.remove([
              for (final t in tracks)
                if (statuses[t.key] != null) t.key,
            ]),
          ),
        ),
      TrackAction(
        icon: Icons.queue_music_rounded,
        label: AppStrings.addToQueue,
        onSelected: () =>
            unawaited(ref.read(playbackControllerProvider).addLast(tracks)),
      ),
      if (!playlist.readOnly) ...[
        TrackAction(
          icon: Icons.edit_outlined,
          label: AppStrings.rename,
          onSelected: () async {
            final name = await askName(
              context,
              title: AppStrings.renamePlaylist,
              initial: playlist.name,
            );
            if (name == null || !context.mounted) return;
            await runWithMessage(
              context,
              () => repository.rename(playlist.key, name),
            );
          },
        ),
        TrackAction(
          icon: Icons.delete_forever_outlined,
          label: AppStrings.deletePlaylist,
          onSelected: () async {
            final isSure = await confirm(
              context,
              title: AppStrings.deletePlaylist,
              body: playlist.key.isLocal
                  ? AppStrings.deleteLocalPlaylistBody(playlist.name)
                  : AppStrings.deletePlaylistBody(playlist.name),
              action: AppStrings.delete,
            );
            if (!isSure || !context.mounted) return;
            final navigator = Navigator.of(context);
            final isDeleted = await runWithMessage(
              context,
              () => repository.delete(playlist.key),
            );
            if (isDeleted) navigator.popUntil((route) => route.isFirst);
          },
        ),
      ],
    ]);
  }
}
