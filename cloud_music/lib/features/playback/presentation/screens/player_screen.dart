import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/covers/cover_ref.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/messages.dart';
import '../../../../shared/track_actions.dart';
import '../../../../shared/widgets/cover_art.dart';
import '../../../../shared/widgets/cover_tint.dart';
import '../../../../shared/widgets/favourite_button.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../downloads/domain/download_item.dart';
import '../../../downloads/downloads_di.dart';
import '../../../library/domain/entities/track.dart';
import '../../../library/presentation/widgets/artist_label.dart';
import '../../domain/entities/playback_state.dart';
import '../../playback_di.dart';
import '../widgets/player_deck.dart';

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  static const _smallestCover = 140.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (track, label, phase) = ref.watch(
      playbackProvider.select((s) => (s.track, s.queue.label, s.phase)),
    );
    if (track == null) {
      return const Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              DetailTopBar(isModal: true),
              Expanded(child: MessageView(body: AppStrings.nothingPlaying)),
            ],
          ),
        ),
      );
    }
    final isWaiting = phase == PlayPhase.waiting;
    return Scaffold(
      body: CoverTint(
        cover: track.cover,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) {
              final gap = PlayerDeck.gapFor(context, box);
              final widest = box.maxWidth - PlayerDeck.side * 2;
              // Thông báo chờ lấy chỗ của ảnh bìa, nên nút bấm không nhảy.
              final note = isWaiting
                  ? _WaitingNote.heightFor(context) + _WaitingNote.gap
                  : 0.0;
              final coverSize = min(
                isWaiting ? widest - 52 : widest,
                max(
                  _smallestCover,
                  box.maxHeight -
                      PlayerDeck.heightWithoutCover(context) -
                      gap * 2 -
                      note,
                ),
              );
              return SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      DetailTopBar(
                        isModal: true,
                        overline: label == null || label == track.albumTitle
                            ? AppStrings.playingFromAlbum
                            : AppStrings.playingFrom,
                        title: label ?? track.albumTitle,
                        trailing: IconButton(
                          onPressed: () => showTrackActions(
                            context,
                            track,
                            isFullScreen: true,
                          ),
                          tooltip: AppStrings.more,
                          icon: const Icon(Icons.more_horiz_rounded),
                        ),
                      ),
                      Column(
                        children: [
                          _Cover(track, dimension: coverSize),
                          SizedBox(width: coverSize, child: const _NextSong()),
                          if (isWaiting) ...[
                            const _WaitingNote(),
                            const SizedBox(height: _WaitingNote.gap),
                          ],
                          _TitleRow(track),
                          const SizedBox(height: 8),
                          PlayerDeck(gap: gap),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover(this.track, {required this.dimension});

  final Track track;
  final double dimension;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      boxShadow: const [
        BoxShadow(
          color: Color(0x42000000),
          blurRadius: 36,
          offset: Offset(0, 14),
        ),
      ],
    ),
    child: CoverArt(
      track.cover,
      dimension: dimension,
      size: CoverSize.full,
      radius: 8,
    ),
  );
}

/// Tên bài kế tiếp, thẳng mép trái ảnh bìa. Hết bài thì để trống chỗ, để ảnh
/// bìa không đổi cỡ giữa các bài.
class _NextSong extends ConsumerWidget {
  const _NextSong();

  static const _height = 48.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final title = ref.watch(
      playbackProvider.select((s) => s.queue.next()?.current?.title),
    );
    if (title == null) return const SizedBox(height: _height);
    final muted = context.colors.textMuted;
    return Semantics(
      button: true,
      label: AppStrings.nextSong(title),
      excludeSemantics: true,
      onTap: () => _open(context),
      child: InkWell(
        onTap: () => _open(context),
        child: SizedBox(
          height: _height,
          child: Row(
            children: [
              Icon(Icons.skip_next_rounded, size: 16, color: muted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: muted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static void _open(BuildContext context) =>
      unawaited(Navigator.of(context).pushNamed(AppRoutes.queue));
}

class _WaitingNote extends ConsumerWidget {
  const _WaitingNote();

  static const gap = 18.0;

  /// Chữ hệ thống lớn thì cho xuống dòng, để vẫn đọc được giờ phát tiếp.
  static int _linesFor(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(10) > 11 ? 2 : 1;

  static double heightFor(BuildContext context) =>
      18 + MediaQuery.textScalerOf(context).scale(38.0 * _linesFor(context));

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final lines = _linesFor(context);
    final position = ref.watch(
      playbackPositionProvider.select((p) => formatDuration(p.position)),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: PlayerDeck.side),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: heightFor(context)),
        child: Panel(
          padding: const EdgeInsets.only(left: 14),
          child: Row(
            children: [
              Icon(
                Icons.wifi_rounded,
                size: 22,
                color: context.colors.textMuted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.waitingTitle,
                        maxLines: lines,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium?.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        AppStrings.waitingBody(position),
                        maxLines: lines,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton(
                onPressed: () => unawaited(_playDownloaded(context, ref)),
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: context.colors.accent,
                ),
                child: const Text(AppStrings.playDownloaded),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Future<void> _playDownloaded(
    BuildContext context,
    WidgetRef ref,
  ) async {
    // Đọc thẳng từ kho: provider có thể đang tạm dừng khi không ai theo dõi.
    final player = ref.read(playbackControllerProvider);
    final items = await ref.read(downloadRepositoryProvider).watchAll().first;
    final tracks = [
      for (final item in items)
        if (item.status == DownloadStatus.done) item.track,
    ];
    if (tracks.isEmpty) {
      if (context.mounted) showMessage(context, AppStrings.noDownloads);
      return;
    }
    await player.playTracks(tracks, label: AppStrings.downloads);
  }
}

class _TitleRow extends ConsumerWidget {
  const _TitleRow(this.track);

  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final colors = context.colors;
    final status = ref.watch(downloadStatusProvider(track.key));
    return Padding(
      // Bên phải bớt đi phần lề sẵn có trong nút tải.
      padding: const EdgeInsets.only(
        left: PlayerDeck.side,
        right: PlayerDeck.side - 12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.headlineMedium?.copyWith(
                    fontSize: 23,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  artistLabel(track.artist),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyLarge?.copyWith(color: colors.textMuted),
                ),
              ],
            ),
          ),
          FavouriteButton(track.key),
          // Nhạc trong máy thì không có gì để tải.
          if (!track.key.isLocal)
            switch (status) {
              DownloadStatus.done => Padding(
                padding: const EdgeInsets.all(12),
                child: Icon(
                  Icons.download_done_rounded,
                  color: colors.success,
                  semanticLabel: AppStrings.downloaded,
                ),
              ),
              DownloadStatus.queued || DownloadStatus.running => Padding(
                padding: const EdgeInsets.all(14),
                child: SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: colors.accent,
                    semanticsLabel: AppStrings.loading,
                  ),
                ),
              ),
              _ => IconButton(
                onPressed: () => unawaited(
                  ref.read(downloadRepositoryProvider).add([track]),
                ),
                tooltip: AppStrings.download,
                icon: const Icon(Icons.download_rounded),
              ),
            },
        ],
      ),
    );
  }
}
