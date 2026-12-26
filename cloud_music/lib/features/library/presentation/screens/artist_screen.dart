import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../playback/playback_di.dart';
import '../../domain/entities/artist.dart';
import '../../library_di.dart';
import '../widgets/album_grid.dart';
import '../widgets/artist_label.dart';

class ArtistScreen extends ConsumerWidget {
  const ArtistScreen(this.artist, {super.key});

  final Artist artist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final albums = ref.watch(artistAlbumsProvider(artist.sortKey)).value;

    Future<void> play({required bool shuffle}) async {
      final tracks = await ref
          .read(libraryRepositoryProvider)
          .artistTracks(artist.sortKey);
      await ref
          .read(playbackControllerProvider)
          .playTracks(tracks, label: artist.name, shuffle: shuffle);
    }

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            const SliverToBoxAdapter(child: DetailTopBar()),
            SliverToBoxAdapter(
              child: ScreenHeader(
                title: artistLabel(artist.name),
                subtitle:
                    '${AppStrings.albumCount(artist.albumCount)}, '
                    '${AppStrings.songCount(artist.songCount)}',
                actions: [
                  IconButton(
                    onPressed: () => play(shuffle: true),
                    tooltip: AppStrings.shuffle,
                    icon: const Icon(Icons.shuffle_rounded),
                  ),
                  RoundButton(
                    icon: Icons.play_arrow_rounded,
                    iconSize: 34,
                    dimension: 56,
                    label: AppStrings.play,
                    onPressed: () => play(shuffle: false),
                  ),
                ],
              ),
            ),
            if (albums == null)
              const SliverToBoxAdapter(child: LoadingView())
            else
              AlbumGrid(albums, showYear: true),
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ),
      ),
    );
  }
}
