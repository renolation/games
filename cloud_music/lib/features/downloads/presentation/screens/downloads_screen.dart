import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/messages.dart';
import '../../../../shared/track_actions.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/cover_art.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../library/library_di.dart';
import '../../../playback/playback_di.dart';
import '../../../settings/settings_di.dart';
import '../../../sources/sources_di.dart';
import '../../domain/download_item.dart';
import '../../downloads_di.dart';

class DownloadsScreen extends ConsumerWidget {
  const DownloadsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(downloadsProvider).value;
    final hasServer = ref.watch(accountsProvider.select((a) => a.isNotEmpty));
    final groups = DownloadGroup.from(items ?? const []);
    final bytes = (items ?? const <DownloadItem>[]).fold(
      0,
      (sum, item) => sum + item.sizeBytes,
    );
    final done = [
      for (final item in items ?? const <DownloadItem>[])
        if (item.status == DownloadStatus.done) item.track,
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenHeader(
              title: AppStrings.downloads,
              subtitle: AppStrings.downloadsSubtitle,
              actions: [
                if (done.isNotEmpty)
                  RoundButton(
                    icon: Icons.shuffle_rounded,
                    label: AppStrings.shuffle,
                    onPressed: () => unawaited(
                      ref
                          .read(playbackControllerProvider)
                          .playTracks(
                            done,
                            label: AppStrings.downloads,
                            shuffle: true,
                          ),
                    ),
                  ),
              ],
            ),
            if (hasServer)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  screenPadding,
                  0,
                  screenPadding,
                  10,
                ),
                child: _SummaryPanel(bytes: bytes),
              ),
            Expanded(
              child: items == null
                  ? const LoadingView()
                  : groups.isEmpty && !hasServer
                  ? MessageView(
                      body: AppStrings.emptyDownloadsLocal,
                      actionLabel: AppStrings.connectServer,
                      onAction: () => unawaited(
                        Navigator.of(
                          context,
                          rootNavigator: true,
                        ).pushNamed(AppRoutes.connect),
                      ),
                    )
                  : groups.isEmpty
                  ? const MessageView(body: AppStrings.emptyDownloads)
                  : ListView.builder(
                      itemCount: groups.length,
                      itemBuilder: (context, index) => _GroupRow(groups[index]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryPanel extends ConsumerWidget {
  const _SummaryPanel({required this.bytes});

  final int bytes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final wifiOnly = ref.watch(settingsProvider.select((s) => s.wifiOnly));
    final hold = switch (ref.watch(downloadHoldProvider)) {
      DownloadHold.none => null,
      DownloadHold.waitingForWifi => AppStrings.waitingWifi,
      DownloadHold.waitingForNetwork => AppStrings.waitingNetwork,
      DownloadHold.diskFull => AppStrings.diskFull,
    };
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 12, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.musicSize(formatBytes(bytes)),
            style: text.titleMedium,
          ),
          if (hold != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  hold,
                  style: text.bodyMedium?.copyWith(color: context.colors.error),
                ),
              ),
            ),
          MergeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppStrings.wifiOnly, style: text.titleMedium),
                      Text(
                        wifiOnly
                            ? AppStrings.wifiOnlyBody
                            : AppStrings.anyNetworkBody,
                        style: text.bodyMedium,
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: wifiOnly,
                  onChanged: (value) => ref
                      .read(settingsProvider.notifier)
                      .setWifiOnly(enabled: value),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupRow extends ConsumerWidget {
  const _GroupRow(this.group);

  final DownloadGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final track = group.first;
    final albumKey = track.albumKey;
    final title = track.albumTitle.isEmpty ? track.title : track.albumTitle;
    final repository = ref.read(downloadRepositoryProvider);
    // Số bài của cả album, để biết đã tải đủ hay mới một phần.
    final albumTotal = albumKey == null
        ? group.total
        : ref.watch(albumTracksProvider(albumKey)).value?.length ?? group.total;

    final (subtitle, trailing) = group.isActive
        ? (
            Text(
              AppStrings.downloading(group.done, group.total),
              style: text.bodyMedium,
            ),
            IconButton(
              tooltip: AppStrings.cancelDownload,
              onPressed: () => unawaited(
                repository.remove([
                  for (final item in group.items)
                    if (item.status != DownloadStatus.done) item.track.key,
                ]),
              ),
              icon: SizedBox.square(
                dimension: 30,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      strokeWidth: 3,
                      color: colors.accent,
                      backgroundColor: colors.outline,
                      value: group.done / group.total,
                    ),
                    Icon(Icons.close_rounded, size: 16, color: colors.text),
                  ],
                ),
              ),
            ),
          )
        : group.failed > 0
        ? (
            Text(
              AppStrings.incomplete(group.failed),
              style: text.bodyMedium?.copyWith(color: colors.error),
            ),
            SoftButton(
              label: AppStrings.tryAgain,
              onPressed: () => unawaited(
                repository.retry([
                  for (final item in group.items)
                    if (item.status == DownloadStatus.failed) item.track.key,
                ]),
              ),
            ),
          )
        : (
            Text(
              group.done >= albumTotal
                  ? AppStrings.allChecked(group.done)
                  : AppStrings.partlyChecked(group.done, albumTotal),
              style: text.bodyMedium,
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(
                Icons.check_rounded,
                color: colors.success,
                semanticLabel: AppStrings.downloaded,
              ),
            ),
          );

    return InkWell(
      onTap: albumKey == null
          ? null
          : () => unawaited(
              Navigator.of(context)
                  .pushNamed(AppRoutes.album, arguments: albumKey),
            ),
      onLongPress: () => showActions(context, [
        TrackAction(
          icon: Icons.delete_outline_rounded,
          label: AppStrings.removeDownload,
          onSelected: () async {
            final isSure = await confirm(
              context,
              title: AppStrings.removeDownload,
              body: AppStrings.removeDownloadBody(title),
              action: AppStrings.remove,
            );
            if (!isSure) return;
            await repository.remove([
              for (final item in group.items) item.track.key,
            ]);
          },
        ),
      ]),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(screenPadding, 9, 8, 9),
        child: Row(
          children: [
            CoverArt(track.cover, dimension: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium,
                  ),
                  subtitle,
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ),
      ),
    );
  }
}
