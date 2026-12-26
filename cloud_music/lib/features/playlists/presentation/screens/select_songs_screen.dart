import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../library/presentation/widgets/artist_label.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/utils/text_normalizer.dart';
import '../../../../shared/messages.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/cover_art.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../downloads/downloads_di.dart';
import '../../../library/domain/entities/track.dart';
import '../../../library/library_di.dart';
import '../../../playback/playback_di.dart';
import '../../../sources/sources_di.dart';
import '../../domain/entities/playlist.dart';
import '../../playlists_di.dart';

/// Chọn nhiều bài để thêm vào [playlist], phát kế tiếp hoặc tải.
class SelectSongsScreen extends ConsumerStatefulWidget {
  const SelectSongsScreen(this.playlist, {super.key});

  final Playlist playlist;

  @override
  ConsumerState<SelectSongsScreen> createState() => _SelectSongsScreenState();
}

class _SelectSongsScreenState extends ConsumerState<SelectSongsScreen> {
  /// Giữ thứ tự bấm chọn: bài chọn trước vào playlist trước.
  final _selected = <Track>{};
  String _query = '';
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    final words = normalizeForSearch(_query).split(' ');
    final accountId = widget.playlist.key.accountId;
    // Chỉ hiện bài cùng nguồn với playlist.
    final songs = [
      for (final track in ref.watch(songsProvider).value ?? const <Track>[])
        if (track.key.accountId == accountId &&
            (_query.isEmpty || _matches(track, words)))
          track,
    ];
    final counts = ref.watch(songCountsProvider).value ?? const {};
    final isAllSelected = songs.isNotEmpty && songs.every(_selected.contains);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            DetailTopBar(
              title: AppStrings.addTo(widget.playlist.name),
              trailing: TextButton(
                onPressed: songs.isEmpty
                    ? null
                    : () => setState(
                        () => isAllSelected
                            ? _selected.removeAll(songs)
                            : _selected.addAll(songs),
                      ),
                child: Text(
                  isAllSelected ? AppStrings.selectNone : AppStrings.selectAll,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                screenPadding,
                0,
                screenPadding,
                12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppStrings.selected(_selected.length),
                    style: text.headlineMedium,
                  ),
                  // Không nói thì người dùng tưởng thư viện thiếu bài.
                  if (counts.length > 1)
                    Text(
                      AppStrings.onlyFrom(_sourceName(accountId)),
                      style: text.bodyMedium,
                    ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (value) => setState(() => _query = value.trim()),
                    autocorrect: false,
                    decoration: const InputDecoration(
                      hintText: AppStrings.searchHint,
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: songs.isEmpty && _query.isNotEmpty
                  ? MessageView(body: AppStrings.noResults(_query))
                  : ListView.builder(
                      itemCount: songs.length,
                      itemBuilder: (context, index) => _SelectableRow(
                        track: songs[index],
                        isSelected: _selected.contains(songs[index]),
                        onChanged: () => setState(() {
                          final track = songs[index];
                          if (!_selected.remove(track)) _selected.add(track);
                        }),
                      ),
                    ),
            ),
            _Actions(
              count: _selected.length,
              isSaving: _isSaving,
              onAdd: _add,
              onPlayNext: () {
                unawaited(
                  ref
                      .read(playbackControllerProvider)
                      .playNext(_selected.toList()),
                );
                showMessage(context, AppStrings.willPlayNext);
              },
              onDownload: widget.playlist.key.isLocal
                  ? null
                  : () => unawaited(
                      ref
                          .read(downloadRepositoryProvider)
                          .add(_selected.toList()),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _sourceName(String accountId) => widget.playlist.key.isLocal
      ? AppStrings.thisPhone.toLowerCase()
      : ref
                .watch(accountsProvider)
                .where((a) => a.id == accountId)
                .firstOrNull
                ?.name ??
            '';

  static bool _matches(Track track, List<String> words) {
    final text = normalizeForSearch(
      '${track.title} ${track.artist} ${track.albumTitle}',
    );
    return words.every(text.contains);
  }

  Future<void> _add() async {
    setState(() => _isSaving = true);
    final isAdded = await runWithMessage(
      context,
      () => ref.read(playlistRepositoryProvider).addTracks(
        widget.playlist.key,
        [for (final track in _selected) track.key],
      ),
      done: AppStrings.addedTo(widget.playlist.name),
    );
    if (!mounted) return;
    setState(() => _isSaving = false);
    if (isAdded) Navigator.of(context).pop();
  }
}

class _SelectableRow extends StatelessWidget {
  const _SelectableRow({
    required this.track,
    required this.isSelected,
    required this.onChanged,
  });

  final Track track;
  final bool isSelected;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return CheckboxListTile(
      value: isSelected,
      onChanged: (_) => onChanged(),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: const EdgeInsets.only(left: 8, right: screenPadding),
      title: Row(
        children: [
          CoverArt(track.cover, dimension: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium,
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
          const SizedBox(width: 12),
          Text(formatDuration(track.duration), style: text.bodyMedium),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({
    required this.count,
    required this.isSaving,
    required this.onAdd,
    required this.onPlayNext,
    required this.onDownload,
  });

  final int count;
  final bool isSaving;
  final VoidCallback onAdd;
  final VoidCallback onPlayNext;

  /// Null khi không có gì để tải: nhạc đã nằm trong máy.
  final VoidCallback? onDownload;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(screenPadding, 14, screenPadding, 14),
    decoration: BoxDecoration(
      color: context.colors.surface,
      border: Border(top: BorderSide(color: context.colors.outline)),
    ),
    child: Column(
      children: [
        PrimaryButton(
          label: AppStrings.addN(count),
          isBusy: isSaving,
          onPressed: count == 0 ? null : onAdd,
        ),
        const SizedBox(height: 10),
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: SoftButton(
                icon: Icons.playlist_play_rounded,
                label: AppStrings.playNext,
                onPressed: count == 0 ? null : onPlayNext,
              ),
            ),
            if (onDownload != null)
              Expanded(
                child: SoftButton(
                  icon: Icons.download_rounded,
                  label: AppStrings.download,
                  onPressed: count == 0 ? null : onDownload,
                ),
              ),
          ],
        ),
      ],
    ),
  );
}
