import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/layout.dart';
import '../../domain/entities/music_folder.dart';
import '../../library_di.dart';
import 'folder_rows.dart';

/// Tầng đầu của các ổ nhớ.
class FoldersView extends ConsumerWidget {
  const FoldersView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final volumes = ref.watch(volumesProvider);
    if (volumes == null) return const LoadingView();
    return CustomScrollView(
      key: const PageStorageKey('folders'),
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        for (final volume in volumes) ...[
          // Nhạc chỉ nằm ở một chỗ thì tên chỗ đó không giúp gì.
          if (volumes.length > 1)
            SliverToBoxAdapter(child: _VolumeTitle(volume)),
          FolderContents(volume),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }
}

class _VolumeTitle extends StatelessWidget {
  const _VolumeTitle(this.volume);

  final MusicFolder volume;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(screenPadding, 14, screenPadding, 8),
    child: Row(
      children: [
        Icon(volumeIcon(volume), size: 20, color: context.colors.textMuted),
        const SizedBox(width: 10),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              volumeLabel(volume),
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
        ),
        Text(
          AppStrings.songCount(volume.allSongs.length),
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    ),
  );
}
