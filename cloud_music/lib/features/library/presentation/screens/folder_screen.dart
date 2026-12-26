import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../playback/playback_di.dart';
import '../../domain/entities/music_folder.dart';
import '../../library_di.dart';
import '../widgets/folder_rows.dart';

class FolderScreen extends ConsumerStatefulWidget {
  const FolderScreen(this.path, {super.key});

  final String path;

  @override
  ConsumerState<FolderScreen> createState() => _FolderScreenState();
}

class _FolderScreenState extends ConsumerState<FolderScreen> {
  final _query = TextEditingController();
  bool _isSearching = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  void _setSearching(bool value) {
    _query.clear();
    setState(() => _isSearching = value);
  }

  @override
  Widget build(BuildContext context) {
    final folder = ref.watch(folderProvider(widget.path));
    final isLoading = ref.watch(volumesProvider) == null;
    return PopScope(
      canPop: !_isSearching,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setSearching(false);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              if (_isSearching)
                _SearchBar(
                  controller: _query,
                  onClose: () => _setSearching(false),
                )
              else
                DetailTopBar(
                  trailing: folder == null
                      ? null
                      : IconButton(
                          onPressed: () => _setSearching(true),
                          tooltip: AppStrings.searchFolder,
                          icon: const Icon(Icons.search_rounded),
                        ),
                ),
              Expanded(
                child: isLoading
                    ? const LoadingView()
                    : folder == null
                    ? const MessageView(body: AppStrings.folderGone)
                    : _isSearching
                    ? ListenableBuilder(
                        listenable: _query,
                        builder: (context, _) => _Results(folder, _query.text),
                      )
                    : _Contents(folder),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({required this.controller, required this.onClose});

  final TextEditingController controller;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(screenPadding, 8, 6, 8),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            autofocus: true,
            autocorrect: false,
            textInputAction: TextInputAction.search,
            // Để ô này giữ con trỏ thì đóng menu của bài là bàn phím bật lại.
            onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
            decoration: const InputDecoration(
              hintText: AppStrings.searchFolder,
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        IconButton(
          onPressed: onClose,
          tooltip: AppStrings.close,
          icon: const Icon(Icons.close_rounded),
        ),
      ],
    ),
  );
}

class _Results extends ConsumerWidget {
  const _Results(this.folder, this.query);

  final MusicFolder folder;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = query.trim();
    if (text.isEmpty) return const SizedBox.shrink();
    final songs = folder.search(text);
    if (songs.isEmpty) return MessageView(body: AppStrings.noResults(text));
    return ListView.builder(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: songs.length,
      itemBuilder: (context, index) => FileRow(
        track: songs[index],
        onPlay: () => unawaited(
          ref
              .read(playbackControllerProvider)
              .playTracks(songs, label: folder.name, startAt: index),
        ),
      ),
    );
  }
}

class _Contents extends ConsumerWidget {
  const _Contents(this.folder);

  final MusicFolder folder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = folder.allSongs;
    final text = Theme.of(context).textTheme;
    final length = songs.fold(Duration.zero, (sum, t) => sum + t.duration);
    void play({required bool shuffle}) => unawaited(
      ref
          .read(playbackControllerProvider)
          .playTracks(songs, label: folder.name, shuffle: shuffle),
    );
    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _FolderPath(folder.parents),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  screenPadding,
                  0,
                  screenPadding,
                  10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        folder.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.headlineLarge?.copyWith(fontSize: 30),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${AppStrings.songCount(songs.length)}, '
                      '${formatLength(length)}',
                      style: text.bodyMedium,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      spacing: 10,
                      children: [
                        Expanded(
                          child: _WideButton(
                            icon: Icons.play_arrow_rounded,
                            label: AppStrings.play,
                            isMain: true,
                            onPressed: () => play(shuffle: false),
                          ),
                        ),
                        Expanded(
                          child: _WideButton(
                            icon: Icons.shuffle_rounded,
                            label: AppStrings.shuffle,
                            onPressed: () => play(shuffle: true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        FolderContents(folder),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }
}

/// "SD card > FLAC", bấm vào tầng nào thì về tầng đó.
class _FolderPath extends StatelessWidget {
  const _FolderPath(this.parents);

  final List<MusicFolder> parents;

  @override
  Widget build(BuildContext context) {
    final muted = context.colors.textMuted;
    return Semantics(
      container: true,
      label: AppStrings.folderPath,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        // Đường dẫn dài thì thấy phần gần nhất trước.
        reverse: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: screenPadding - 4),
          child: Row(
            children: [
              for (final (i, parent) in parents.indexed) ...[
                if (i > 0)
                  Icon(Icons.chevron_right_rounded, size: 16, color: muted),
                TextButton(
                  onPressed: () => Navigator.of(context).popUntil(
                    (route) =>
                        route.isFirst ||
                        route.settings.arguments == parent.path,
                  ),
                  style: TextButton.styleFrom(
                    foregroundColor: muted,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    minimumSize: const Size(44, 44),
                    textStyle: Theme.of(context).textTheme.bodyMedium,
                  ),
                  child: Text(
                    parent.isVolume ? volumeLabel(parent) : parent.name,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _WideButton extends StatelessWidget {
  const _WideButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.isMain = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool isMain;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return OutlinedButton.icon(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(48),
        shape: const StadiumBorder(),
        backgroundColor: isMain ? colors.accent : null,
        foregroundColor: isMain ? colors.onAccent : colors.text,
        side: isMain
            ? BorderSide.none
            : BorderSide(color: colors.control, width: 1.5),
        textStyle: Theme.of(context).textTheme.labelLarge,
      ),
      icon: Icon(icon, size: 22),
      label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
    );
  }
}
