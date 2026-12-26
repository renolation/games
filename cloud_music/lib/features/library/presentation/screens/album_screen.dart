import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/covers/cover_ref.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/track_actions.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/cover_art.dart';
import '../../../../shared/widgets/cover_tint.dart';
import '../../../../shared/widgets/download_button.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../../shared/widgets/track_row.dart';
import '../../../playback/playback_di.dart';
import '../../domain/entities/album.dart';
import '../../domain/entities/media_key.dart';
import '../../domain/entities/track.dart';
import '../../library_di.dart';
import '../widgets/artist_label.dart';

class AlbumScreen extends ConsumerWidget {
  const AlbumScreen(this.albumKey, {super.key});

  final MediaKey albumKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final album = ref.watch(albumProvider(albumKey));
    final tracks = ref.watch(albumTracksProvider(albumKey)).value ?? const [];
    return Scaffold(
      body: switch (album) {
        AsyncData(:final value?) => CoverTint(
          cover: value.cover,
          child: _AlbumBody(value, tracks),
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

class _AlbumBody extends ConsumerWidget {
  const _AlbumBody(this.album, this.tracks);

  final Album album;
  final List<Track> tracks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.read(playbackControllerProvider);
    final text = Theme.of(context).textTheme;
    final length = tracks.fold(Duration.zero, (sum, t) => sum + t.duration);
    final hasDiscs = tracks.any((t) => (t.discNo ?? 1) > 1);
    // Album cùng một định dạng thì chỉ cần ghi một lần ở đầu.
    final formats = {for (final t in tracks) _format(t)};

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: DetailTopBar(
              trailing: IconButton(
                onPressed: tracks.isEmpty
                    ? null
                    : () => _openMenu(context, ref),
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
                  CoverArt(
                    album.cover,
                    dimension: 132,
                    size: CoverSize.full,
                    radius: 6,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          album.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: text.headlineMedium?.copyWith(
                            fontSize: album.title.length > 24 ? 21 : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          artistLabel(album.artist),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleMedium?.copyWith(fontSize: 15),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (album.year != null) '${album.year}',
                            AppStrings.songCount(tracks.length),
                            formatLength(length),
                          ].join(', '),
                          style: text.bodyMedium,
                        ),
                        if (formats.length == 1 && formats.first.isNotEmpty)
                          Text(formats.first, style: text.bodyMedium),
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
                  if (!album.key.isLocal) ...[
                    DownloadButton(tracks: tracks, name: album.title),
                    const SizedBox(width: 6),
                  ],
                  IconButton(
                    onPressed: tracks.isEmpty
                        ? null
                        : () => unawaited(
                            player.playTracks(
                              tracks,
                              label: album.title,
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
                            player.playTracks(tracks, label: album.title),
                          ),
                  ),
                ],
              ),
            ),
          ),
          SliverList.builder(
            itemCount: tracks.length,
            itemBuilder: (context, index) {
              final track = tracks[index];
              final disc = track.discNo ?? 1;
              final isNewDisc =
                  hasDiscs &&
                  (index == 0 || (tracks[index - 1].discNo ?? 1) != disc);
              final row = TrackRow(
                track: track,
                number: track.trackNo ?? 0,
                // Tuyển tập nhiều ca sĩ thì mới cần ghi tên từng người.
                subtitle: track.artist == album.artist
                    ? null
                    : artistLabel(track.artist),
                onPlay: () => unawaited(
                  player.playTracks(tracks, label: album.title, startAt: index),
                ),
              );
              if (!isNewDisc) return row;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(screenPadding, 12, 0, 4),
                    child: Text(
                      AppStrings.disc(disc),
                      style: text.titleMedium?.copyWith(
                        fontSize: 14,
                        color: context.colors.textMuted,
                      ),
                    ),
                  ),
                  row,
                ],
              );
            },
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 16)),
        ],
      ),
    );
  }

  static String _format(Track track) => [
    if (track.suffix case final suffix?) suffix.toUpperCase(),
    if (track.bitDepth case final depth?) '$depth-bit',
  ].join(' ');

  void _openMenu(BuildContext context, WidgetRef ref) {
    final player = ref.read(playbackControllerProvider);
    showActions(context, [
      TrackAction(
        icon: Icons.playlist_play_rounded,
        label: AppStrings.playNext,
        onSelected: () => unawaited(player.playNext(tracks)),
      ),
      TrackAction(
        icon: Icons.queue_music_rounded,
        label: AppStrings.addToQueue,
        onSelected: () => unawaited(player.addLast(tracks)),
      ),
      TrackAction(
        icon: Icons.playlist_add_rounded,
        label: AppStrings.addToPlaylist,
        onSelected: () => unawaited(addToPlaylist(context, tracks)),
      ),
    ]);
  }
}
