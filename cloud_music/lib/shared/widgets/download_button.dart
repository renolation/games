import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../features/downloads/domain/download_item.dart';
import '../../features/downloads/downloads_di.dart';
import '../../features/library/domain/entities/track.dart';
import '../messages.dart';
import 'buttons.dart';

/// Nút tải của cả album hoặc playlist, đổi theo tiến độ.
class DownloadButton extends ConsumerWidget {
  const DownloadButton({super.key, required this.tracks, required this.name});

  final List<Track> tracks;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final all = ref.watch(downloadStatusesProvider);
    final statuses = [for (final track in tracks) all[track.key]];
    final repository = ref.read(downloadRepositoryProvider);
    final done = statuses.where((s) => s == DownloadStatus.done).length;
    final isActive = statuses.any(
      (s) => s == DownloadStatus.queued || s == DownloadStatus.running,
    );
    if (tracks.isNotEmpty && done == tracks.length) {
      return SoftButton(
        icon: Icons.check_rounded,
        label: AppStrings.downloaded,
        onPressed: () async {
          final isSure = await confirm(
            context,
            title: AppStrings.removeDownload,
            body: AppStrings.removeDownloadBody(name),
            action: AppStrings.remove,
          );
          if (isSure) await repository.remove([for (final t in tracks) t.key]);
        },
      );
    }
    if (isActive) {
      return SoftButton(
        icon: Icons.close_rounded,
        label: '$done / ${tracks.length}',
        // Bỏ những bài chưa tải xong, giữ những bài đã có.
        onPressed: () => unawaited(
          repository.remove([
            for (final track in tracks)
              if (all[track.key]
                  case DownloadStatus.queued || DownloadStatus.running)
                track.key,
          ]),
        ),
      );
    }
    return SoftButton(
      icon: Icons.download_rounded,
      label: AppStrings.download,
      onPressed: tracks.isEmpty
          ? null
          : () => unawaited(repository.add(tracks)),
    );
  }
}
