import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../../shared/widgets/track_row.dart';
import '../../../library/domain/entities/track.dart';
import '../../../playback/playback_di.dart';
import '../../../sources/sources_di.dart';
import '../../domain/entities/auto_playlist.dart';
import '../../playlists_di.dart';
import '../widgets/auto_playlist_style.dart';

class AutoPlaylistScreen extends ConsumerWidget {
  const AutoPlaylistScreen(this.list, {super.key});

  final AutoPlaylist list;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = ref.watch(autoPlaylistProvider(list));
    final tracks = loaded.value ?? const <Track>[];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: DetailTopBar()),
            SliverToBoxAdapter(child: _Header(list, tracks)),
            if (loaded.hasError)
              const SliverToBoxAdapter(
                child: MessageView(body: AppStrings.somethingWrong),
              )
            else if (!loaded.hasValue)
              const SliverToBoxAdapter(child: LoadingView())
            else if (tracks.isEmpty)
              SliverToBoxAdapter(child: MessageView(body: list.emptyText))
            else
              for (final (title, start, count) in _groups(ref, tracks)) ...[
                if (title != null)
                  SliverToBoxAdapter(child: SectionTitle(title)),
                SliverList.builder(
                  itemCount: count,
                  itemBuilder: (context, index) => TrackRow(
                    track: tracks[start + index],
                    onPlay: () => _play(ref, tracks, startAt: start + index),
                  ),
                ),
              ],
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ),
      ),
    );
  }

  /// Yêu thích tách theo nguồn, như playlist: bài của server lưu trên server,
  /// bài trong máy lưu trên máy. Chỉ một nguồn thì không cần tiêu đề.
  List<(String?, int, int)> _groups(WidgetRef ref, List<Track> tracks) {
    final accounts = ref.watch(accountsProvider);
    if (list != AutoPlaylist.favourites) return [(null, 0, tracks.length)];
    final groups = <(String?, int, int)>[];
    var start = 0;
    while (start < tracks.length) {
      final key = tracks[start].key;
      final count = tracks
          .skip(start)
          .takeWhile((t) => t.key.accountId == key.accountId)
          .length;
      final name = key.isLocal
          ? AppStrings.thisPhone
          : accounts.where((a) => a.id == key.accountId).firstOrNull?.name;
      groups.add((name, start, count));
      start += count;
    }
    return groups.length == 1 ? [(null, 0, tracks.length)] : groups;
  }

  void _play(
    WidgetRef ref,
    List<Track> tracks, {
    int? startAt,
    bool shuffle = false,
  }) => unawaited(
    ref
        .read(playbackControllerProvider)
        .playTracks(
          tracks,
          label: list.title,
          startAt: startAt,
          shuffle: shuffle,
        ),
  );
}

class _Header extends ConsumerWidget {
  const _Header(this.list, this.tracks);

  final AutoPlaylist list;
  final List<Track> tracks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final (background, foreground) = list.colorsOf(context.colors);
    final player = ref.read(playbackControllerProvider);
    final length = tracks.fold(Duration.zero, (sum, t) => sum + t.duration);
    VoidCallback? play({required bool shuffle}) => tracks.isEmpty
        ? null
        : () => unawaited(
            player.playTracks(tracks, label: list.title, shuffle: shuffle),
          );
    return Padding(
      padding: const EdgeInsets.fromLTRB(screenPadding, 6, 14, 8),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                width: 116,
                height: 116,
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(list.icon, size: 48, color: foreground),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(list.title, style: text.headlineMedium),
                    ),
                    if (tracks.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${AppStrings.songCount(tracks.length)}, '
                        '${formatLength(length)}',
                        style: text.bodyMedium,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              IconButton(
                onPressed: play(shuffle: true),
                tooltip: AppStrings.shuffle,
                icon: const Icon(Icons.shuffle_rounded),
              ),
              const Spacer(),
              RoundButton(
                icon: Icons.play_arrow_rounded,
                iconSize: 34,
                dimension: 56,
                label: AppStrings.play,
                onPressed: play(shuffle: false),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
