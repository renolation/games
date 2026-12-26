import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/format.dart';
import '../../features/downloads/domain/download_item.dart';
import '../../features/downloads/downloads_di.dart';
import '../../features/library/domain/entities/track.dart';
import '../../features/library/presentation/widgets/artist_label.dart';
import '../../features/playback/playback_di.dart';
import '../messages.dart';
import '../track_actions.dart';
import 'cover_art.dart';
import 'layout.dart';

/// Một bài trong danh sách. Bài không phát được lúc này (mất mạng, chưa tải)
/// hiện mờ và báo lý do khi bấm.
class TrackRow extends ConsumerWidget {
  const TrackRow({
    super.key,
    required this.track,
    required this.onPlay,
    this.number,
    this.subtitle,
    this.extraActions = const [],
  });

  /// Chiều cao tối thiểu, ở cỡ chữ mặc định.
  static const extent = 60.0;

  final Track track;
  final VoidCallback onPlay;

  /// Hiện số bài thay cho ảnh bìa, dùng trong màn Album.
  final int? number;
  final String? subtitle;
  final List<TrackAction> extraActions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final isCurrent = ref.watch(
      currentTrackProvider.select((current) => current?.key == track.key),
    );
    final isPlayable = ref.watch(isPlayableProvider(track));
    final isDownloaded =
        ref.watch(downloadStatusProvider(track.key)) == DownloadStatus.done;
    final secondLine =
        subtitle ?? (number == null ? artistLabel(track.artist) : null);

    return InkWell(
      onTap: () =>
          isPlayable ? onPlay() : showMessage(context, AppStrings.offlineTrack),
      onLongPress: () => _openActions(context),
      child: Opacity(
        opacity: isPlayable ? 1 : 0.5,
        child: Padding(
          padding: const EdgeInsets.only(left: screenPadding, right: 6),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: number == null ? extent : 50,
            ),
            child: Row(
              children: [
                if (number case final number?)
                  SizedBox(
                    width: 32,
                    child: Text(
                      number > 0 ? '$number' : '',
                      style: text.bodyMedium?.copyWith(
                        color: isCurrent ? colors.accent : null,
                      ),
                    ),
                  )
                else ...[
                  CoverArt(track.cover, dimension: 46),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        track.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium?.copyWith(
                          color: isCurrent ? colors.accent : null,
                        ),
                      ),
                      if (secondLine != null)
                        Text(
                          secondLine,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium,
                        ),
                    ],
                  ),
                ),
                if (isDownloaded)
                  Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Icon(
                      Icons.check_rounded,
                      size: 18,
                      color: colors.success,
                      semanticLabel: AppStrings.downloaded,
                    ),
                  ),
                const SizedBox(width: 12),
                Text(formatDuration(track.duration), style: text.bodyMedium),
                IconButton(
                  onPressed: () => _openActions(context),
                  tooltip: AppStrings.more,
                  icon: Icon(
                    Icons.more_vert_rounded,
                    size: 20,
                    color: colors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openActions(BuildContext context) =>
      showTrackActions(context, track, extra: extraActions);
}
