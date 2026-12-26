import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/track_actions.dart';
import '../../../../shared/messages.dart';
import '../../../../shared/widgets/cover_art.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../library/domain/entities/track.dart';
import '../../../library/presentation/widgets/artist_label.dart';
import '../../../playlists/playlists_di.dart';
import '../../domain/entities/play_queue.dart';
import '../../playback_di.dart';
import '../widgets/player_deck.dart';
import '../widgets/seek_bar.dart';

class QueueScreen extends ConsumerWidget {
  const QueueScreen({super.key});

  /// Danh sách dài hơn thì chỉ hiện đoạn đầu: không ai kéo tay 10.000 bài.
  static const _visibleUpcoming = 200;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final queue = ref.watch(playbackProvider.select((s) => s.queue));
    final player = ref.read(playbackControllerProvider);
    final track = queue.current;
    final upcoming = [
      for (final index
          in queue.order.skip(queue.position + 1).take(_visibleUpcoming))
        queue.tracks[index],
    ];
    final hasMore = queue.added.isNotEmpty || upcoming.isNotEmpty;
    final label = queue.label;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            DetailTopBar(
              isModal: true,
              title: AppStrings.queue,
              trailing: track == null
                  ? null
                  : Tooltip(
                      message: AppStrings.saveQueue,
                      child: TextButton(
                        onPressed: () => unawaited(_save(context, ref, queue)),
                        child: const Text(AppStrings.save),
                      ),
                    ),
            ),
            if (track == null)
              const Expanded(
                child: MessageView(body: AppStrings.nothingPlaying),
              )
            else
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: PlayerDeck.side,
                          vertical: 6,
                        ),
                        child: _NowPlaying(track),
                      ),
                    ),
                    if (!hasMore)
                      const SliverToBoxAdapter(
                        child: MessageView(body: AppStrings.queueEmpty),
                      ),
                    if (queue.added.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: _QueueTitle(
                          AppStrings.youAdded,
                          onClear: () => unawaited(
                            player.editQueue((q) => q.clearAdded()),
                          ),
                        ),
                      ),
                      _QueueList(
                        tracks: queue.added,
                        onPlay: player.jumpToAdded,
                        onMove: (from, to) =>
                            player.editQueue((q) => q.moveAdded(from, to)),
                        onRemove: (index) =>
                            player.editQueue((q) => q.removeAdded(index)),
                      ),
                    ],
                    if (upcoming.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: _QueueTitle(
                          label == null
                              ? AppStrings.upNext
                              : AppStrings.nextFrom(label),
                        ),
                      ),
                      _QueueList(
                        tracks: upcoming,
                        onPlay: player.jumpToUpcoming,
                        onMove: (from, to) =>
                            player.editQueue((q) => q.moveUpcoming(from, to)),
                        onRemove: (index) =>
                            player.editQueue((q) => q.removeUpcoming(index)),
                      ),
                    ],
                    const SliverToBoxAdapter(child: SizedBox(height: 16)),
                  ],
                ),
              ),
            if (track != null) ...[
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PlayerDeck.side,
                ),
                child: SeekBar(quality: track.shortQuality),
              ),
              const SizedBox(height: 12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: PlayerDeck.side - 12),
                child: PlayerControls(playSize: 64),
              ),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }

  /// Playlist thuộc nguồn của bài đang phát; bài của nguồn khác bị bỏ ra
  /// và người dùng được báo.
  static Future<void> _save(
    BuildContext context,
    WidgetRef ref,
    PlayQueue queue,
  ) async {
    final all = [?queue.current, ...queue.added, ...queue.upcoming];
    final accountId = all.first.key.accountId;
    final keys = [
      for (final track in all)
        if (track.key.accountId == accountId) track.key,
    ];
    final name = await askName(
      context,
      title: AppStrings.newPlaylist,
      initial: queue.label ?? '',
    );
    if (name == null || !context.mounted) return;
    await runWithMessage(
      context,
      () => ref
          .read(playlistRepositoryProvider)
          .create(accountId, name, tracks: keys),
      done: skippedSongsText(accountId, all) ?? AppStrings.addedTo(name),
    );
  }
}

class _QueueTitle extends StatelessWidget {
  const _QueueTitle(this.text, {this.onClear});

  final String text;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: PlayerDeck.side, right: 12),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          if (onClear != null)
            TextButton(
              onPressed: onClear,
              style: TextButton.styleFrom(
                foregroundColor: context.colors.textMuted,
              ),
              child: const Text(AppStrings.clear),
            ),
        ],
      ),
    ),
  );
}

class _NowPlaying extends StatelessWidget {
  const _NowPlaying(this.track);

  final Track track;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: AppStrings.playingNow,
      child: Row(
        children: [
          CoverArt(track.cover, dimension: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                    color: context.colors.accent,
                  ),
                ),
                Text(
                  artistLabel(track.artist),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Kéo để đổi thứ tự, vuốt sang trái để bỏ.
class _QueueList extends StatelessWidget {
  const _QueueList({
    required this.tracks,
    required this.onPlay,
    required this.onMove,
    required this.onRemove,
  });

  final List<Track> tracks;
  final Future<void> Function(int index) onPlay;
  final Future<void> Function(int from, int to) onMove;
  final Future<void> Function(int index) onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    // Một bài có thể xuất hiện nhiều lần, nên khóa gồm cả lần thứ mấy.
    final seen = <Object, int>{};
    final keys = [
      for (final track in tracks)
        ValueKey((
          track.key,
          seen.update(track.key, (n) => n + 1, ifAbsent: () => 0),
        )),
    ];
    return SliverReorderableList(
      itemCount: tracks.length,
      onReorderItem: (from, to) => unawaited(onMove(from, to)),
      itemBuilder: (context, index) {
        final track = tracks[index];
        return Material(
          key: keys[index],
          color: Colors.transparent,
          child: Dismissible(
            key: keys[index],
            direction: DismissDirection.endToStart,
            background: Container(
              alignment: Alignment.centerRight,
              padding: const EdgeInsets.only(right: screenPadding),
              color: colors.surfaceMuted,
              child: Icon(Icons.delete_outline_rounded, color: colors.error),
            ),
            onDismissed: (_) => unawaited(onRemove(index)),
            child: ListTile(
              contentPadding: const EdgeInsets.only(
                left: PlayerDeck.side,
                right: 12,
              ),
              horizontalTitleGap: 12,
              minTileHeight: 56,
              minVerticalPadding: 4,
              leading: CoverArt(track.cover, dimension: 44),
              title: Text(
                track.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.titleMedium,
              ),
              subtitle: Text(
                artistLabel(track.artist),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodyMedium,
              ),
              trailing: ReorderableDragStartListener(
                index: index,
                child: SizedBox.square(
                  dimension: 48,
                  child: Icon(
                    Icons.drag_handle_rounded,
                    color: colors.textMuted,
                    semanticLabel: AppStrings.reorder,
                  ),
                ),
              ),
              onTap: () => unawaited(onPlay(index)),
            ),
          ),
        );
      },
    );
  }
}
