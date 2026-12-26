import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/track_actions.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../playback/playback_di.dart';
import '../../domain/entities/music_folder.dart';
import '../../domain/entities/track.dart';
import 'artist_label.dart';

String volumeLabel(MusicFolder volume) =>
    volume.isPhone ? AppStrings.thisPhone : AppStrings.sdCard;

IconData volumeIcon(MusicFolder volume) =>
    volume.isPhone ? Icons.smartphone_rounded : Icons.sd_card_outlined;

class FolderRow extends StatelessWidget {
  const FolderRow(this.folder, {super.key});

  final MusicFolder folder;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => unawaited(
        Navigator.of(context)
            .pushNamed(AppRoutes.folder, arguments: folder.path),
      ),
      child: Container(
        constraints: const BoxConstraints(minHeight: 60),
        padding: const EdgeInsets.symmetric(
          horizontal: screenPadding,
          vertical: 6,
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: colors.surfaceMuted,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.folder_outlined, size: 23),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    folder.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium,
                  ),
                  Text(
                    AppStrings.folderSummary(
                      folder.allSongs.length,
                      folder.folderCount,
                    ),
                    style: text.bodyMedium,
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: colors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}

/// Một bài hiện theo tên file.
class FileRow extends ConsumerWidget {
  const FileRow({super.key, required this.track, required this.onPlay});

  final Track track;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final isCurrent = ref.watch(
      currentTrackProvider.select((current) => current?.key == track.key),
    );
    final label = fileLabelOf(track);
    final quality = track.depthAndRate;
    return InkWell(
      onTap: onPlay,
      onLongPress: () => showTrackActions(context, track),
      child: Container(
        constraints: const BoxConstraints(minHeight: 58),
        padding: const EdgeInsets.only(left: screenPadding, right: 6),
        child: Row(
          children: [
            Icon(
              Icons.music_note_outlined,
              size: 22,
              color: isCurrent ? colors.accent : colors.textMuted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(
                        color: isCurrent ? colors.accent : null,
                      ),
                    ),
                    Text(
                      artistLabel(track.artist),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(
                        color: isCurrent ? colors.accent : null,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (quality != null) ...[
              const SizedBox(width: 12),
              Text(
                quality,
                style: text.bodyMedium?.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            IconButton(
              onPressed: () => showTrackActions(context, track),
              tooltip: AppStrings.moreFor(label),
              icon: Icon(
                Icons.more_horiz_rounded,
                size: 22,
                color: colors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thư mục con trước, rồi tới bài. Bấm một bài thì phát tiếp theo thứ tự này.
class FolderContents extends ConsumerWidget {
  const FolderContents(this.folder, {super.key});

  final MusicFolder folder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final folders = folder.folders;
    final songs = folder.songs;
    return SliverList.builder(
      itemCount: folders.length + songs.length,
      itemBuilder: (context, index) {
        if (index < folders.length) return FolderRow(folders[index]);
        final all = folder.allSongs;
        final song = index - folders.length;
        return FileRow(
          track: songs[song],
          onPlay: () => unawaited(
            ref
                .read(playbackControllerProvider)
                .playTracks(
                  all,
                  label: folder.isVolume ? volumeLabel(folder) : folder.name,
                  startAt: all.length - songs.length + song,
                ),
          ),
        );
      },
    );
  }
}
