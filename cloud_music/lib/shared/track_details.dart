import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_strings.dart';
import '../core/core_di.dart';
import '../core/utils/format.dart';
import '../features/library/domain/entities/track.dart';
import '../features/library/presentation/widgets/artist_label.dart';
import '../features/playlists/domain/repositories/auto_playlist_repository.dart';
import '../features/playlists/playlists_di.dart';
import 'widgets/layout.dart';

/// Tấm "Song details". Chỉ hiện dòng có dữ liệu, không đoán.
Future<void> showTrackDetails(
  BuildContext context,
  Track track, {
  required String? source,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final plays = await container
      .read(autoPlaylistRepositoryProvider)
      .playsOf(track.key);
  if (!context.mounted) return;
  unawaited(
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) =>
          _Details(track, source, plays, container.read(clockProvider)()),
    ),
  );
}

class _Details extends StatelessWidget {
  const _Details(this.track, this.source, this.plays, this.now);

  final Track track;
  final String? source;
  final PlaySummary plays;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final rows = [
      (AppStrings.detailTitle, track.title),
      (AppStrings.detailArtist, artistLabel(track.artist)),
      if (track.albumTitle.isNotEmpty)
        (AppStrings.detailAlbum, track.albumTitle),
      if (track.trackNo case final number?)
        (
          AppStrings.detailNumber,
          AppStrings.trackNumber(number, disc: track.discNo),
        ),
      (AppStrings.detailLength, formatDuration(track.duration)),
      if (track.genre case final genre?) (AppStrings.detailGenre, genre),
      if (track.quality case final quality?) (AppStrings.detailFormat, quality),
      if (track.sizeBytes case final size?)
        (AppStrings.detailSize, formatBytes(size)),
      if (track.addedAt case final added?)
        (AppStrings.detailAdded, formatDaysAgo(added.toLocal(), now)),
      (AppStrings.detailPlays, AppStrings.playCount(plays.plays)),
      if (plays.lastPlayedAt case final last?)
        (AppStrings.detailLastPlayed, formatDaysAgo(last.toLocal(), now)),
      if (source case final source?) (AppStrings.detailSource, source),
    ];
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(screenPadding, 0, screenPadding, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(AppStrings.songDetails, style: text.titleLarge),
            ),
            const SizedBox(height: 8),
            for (final (label, value) in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: MergeSemantics(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(label, style: text.bodyMedium),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 5,
                        child: Text(value, style: text.titleMedium),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
