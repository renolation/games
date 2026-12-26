import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_routes.dart';
import '../core/constants/app_strings.dart';
import '../core/theme/app_colors.dart';
import '../features/downloads/downloads_di.dart';
import '../features/library/domain/entities/media_key.dart';
import '../features/library/domain/entities/track.dart';
import '../features/library/presentation/widgets/artist_label.dart';
import '../features/local_music/local_music_di.dart';
import '../features/playback/playback_di.dart';
import '../features/playlists/playlists_di.dart';
import '../features/sources/sources_di.dart';
import 'messages.dart';
import 'tab_navigation.dart';
import 'widgets/cover_art.dart';
import 'widgets/layout.dart';

class TrackAction {
  const TrackAction({
    required this.icon,
    required this.label,
    required this.onSelected,
  });

  final IconData icon;
  final String label;
  final VoidCallback onSelected;
}

/// Menu của một bài hát. [isFullScreen] khi mở từ màn che cả thanh điều hướng.
void showTrackActions(
  BuildContext context,
  Track track, {
  List<TrackAction> extra = const [],
  bool isFullScreen = false,
}) {
  final container = ProviderScope.containerOf(context, listen: false);
  final player = container.read(playbackControllerProvider);
  final isDownloaded =
      container.read(downloadStatusesProvider)[track.key] != null;
  final albumKey = track.albumKey;
  final source = track.key.isLocal
      ? AppStrings.thisPhone
      : container
            .read(accountsProvider)
            .where((a) => a.id == track.key.accountId)
            .firstOrNull
            ?.name;
  _showActionSheet(
    context,
    header: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: screenPadding),
      leading: CoverArt(track.cover, dimension: 46),
      title: Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          [artistLabel(track.artist), ?track.quality].join(', '),
          ?source,
        ].join('\n'),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    ),
    actions: [
      if (!isFullScreen) ...[
        TrackAction(
          icon: Icons.playlist_play_rounded,
          label: AppStrings.playNext,
          onSelected: () {
            unawaited(player.playNext([track]));
            showMessage(context, AppStrings.willPlayNext);
          },
        ),
        TrackAction(
          icon: Icons.queue_music_rounded,
          label: AppStrings.addToQueue,
          onSelected: () {
            unawaited(player.addLast([track]));
            showMessage(context, AppStrings.addedToQueue);
          },
        ),
      ],
      TrackAction(
        icon: Icons.playlist_add_rounded,
        label: AppStrings.addToPlaylist,
        onSelected: () => unawaited(addToPlaylist(context, [track])),
      ),
      if (track.key.isLocal)
        ...const <TrackAction>[]
      else if (isDownloaded)
        TrackAction(
          icon: Icons.delete_outline_rounded,
          label: AppStrings.removeDownload,
          onSelected: () => unawaited(
            container.read(downloadRepositoryProvider).remove([track.key]),
          ),
        )
      else
        TrackAction(
          icon: Icons.download_rounded,
          label: AppStrings.download,
          onSelected: () => unawaited(
            container.read(downloadRepositoryProvider).add([track]),
          ),
        ),
      if (albumKey != null)
        TrackAction(
          icon: Icons.album_outlined,
          label: AppStrings.goToAlbum,
          onSelected: () {
            if (isFullScreen) {
              Navigator.of(context).popUntil((route) => route.isFirst);
              container.read(tabProvider.notifier).openAlbum(albumKey);
            } else {
              unawaited(
                Navigator.of(context)
                    .pushNamed(AppRoutes.album, arguments: albumKey),
              );
            }
          },
        ),
      ...extra,
    ],
  );
}

void showActions(BuildContext context, List<TrackAction> actions) =>
    _showActionSheet(context, actions: actions);

void _showActionSheet(
  BuildContext context, {
  Widget? header,
  required List<TrackAction> actions,
}) {
  unawaited(
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (header != null) ...[
                header,
                Divider(height: 16, color: sheet.colors.outline),
              ],
              for (final action in actions)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: screenPadding,
                  ),
                  leading: Icon(action.icon, color: sheet.colors.text),
                  title: Text(action.label),
                  onTap: () {
                    Navigator.of(sheet).pop();
                    action.onSelected();
                  },
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Lời báo khi một số bài không vào được playlist của [accountId]. Null khi vào
/// được hết.
String? skippedSongsText(String accountId, Iterable<Track> tracks) {
  final others = tracks
      .map((t) => t.key)
      .where((k) => k.accountId != accountId);
  if (others.isEmpty) return null;
  final isLocal = accountId == MediaKey.localAccountId;
  return others.any((key) => key.isLocal != isLocal)
      ? AppStrings.localSongsSkipped
      : AppStrings.someSongsSkipped;
}

/// Chọn playlist rồi thêm bài. Mỗi playlist thuộc một nguồn, nên chỉ hiện
/// playlist cùng nguồn với bài đầu tiên.
Future<void> addToPlaylist(BuildContext context, List<Track> tracks) async {
  if (tracks.isEmpty) return;
  final container = ProviderScope.containerOf(context, listen: false);
  final accountId = tracks.first.key.accountId;
  final keys = [
    for (final track in tracks)
      if (track.key.accountId == accountId) track.key,
  ];
  final done = skippedSongsText(accountId, tracks);
  final repository = container.read(playlistRepositoryProvider);
  final all = container.read(playlistsProvider).value ?? const [];
  final playlists = all
      .where((p) => p.key.accountId == accountId && !p.readOnly)
      .toList();

  Future<void> createNew() async {
    final name = await askName(context, title: AppStrings.newPlaylist);
    if (name == null || !context.mounted) return;
    await runWithMessage(
      context,
      () => repository.create(accountId, name, tracks: keys),
      done: done ?? AppStrings.addedTo(name),
    );
  }

  final isLocal = accountId == MediaKey.localAccountId;
  // Có playlist mà không hiện ra thì phải nói lý do.
  final note = all.every((p) => p.key.isLocal == isLocal)
      ? null
      : isLocal
      ? AppStrings.phonePlaylistsOnly
      : AppStrings.serverPlaylistsOnly;
  if (playlists.isEmpty && note == null) return createNew();
  _showActionSheet(
    context,
    header: note == null
        ? null
        : ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: screenPadding,
            ),
            title: Text(note, style: Theme.of(context).textTheme.bodyMedium),
          ),
    actions: [
      TrackAction(
        icon: Icons.add_rounded,
        label: AppStrings.newPlaylist,
        onSelected: () => unawaited(createNew()),
      ),
      for (final playlist in playlists)
        TrackAction(
          icon: Icons.queue_music_rounded,
          label: playlist.name,
          onSelected: () => unawaited(
            runWithMessage(
              context,
              () => repository.addTracks(playlist.key, keys),
              done: done ?? AppStrings.addedTo(playlist.name),
            ),
          ),
        ),
    ],
  );
}

/// Tạo playlist mới; có nhiều nguồn thì hỏi lưu ở đâu.
Future<void> createPlaylist(BuildContext context) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final hasPhone = container.read(localMusicProvider).isEnabled;
  final accounts = [
    if (hasPhone) (MediaKey.localAccountId, AppStrings.thisPhone),
    for (final account in container.read(accountsProvider))
      (account.id, account.name),
  ];
  if (accounts.isEmpty) return;

  Future<void> createOn(String accountId) async {
    final name = await askName(context, title: AppStrings.newPlaylist);
    if (name == null || !context.mounted) return;
    await runWithMessage(context, () async {
      final key = await container
          .read(playlistRepositoryProvider)
          .create(accountId, name);
      if (!context.mounted) return;
      unawaited(
        Navigator.of(context).pushNamed(AppRoutes.playlist, arguments: key),
      );
    });
  }

  if (accounts.length == 1) return createOn(accounts.first.$1);
  _showActionSheet(
    context,
    header: const ListTile(
      contentPadding: EdgeInsets.symmetric(horizontal: screenPadding),
      title: Text(AppStrings.chooseSource),
    ),
    actions: [
      for (final (id, name) in accounts)
        TrackAction(
          icon: id == MediaKey.localAccountId
              ? Icons.smartphone_rounded
              : Icons.dns_outlined,
          label: name,
          onSelected: () => unawaited(createOn(id)),
        ),
    ],
  );
}
