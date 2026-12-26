import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../shared/widgets/layout.dart';
import '../../library_di.dart';
import 'album_grid.dart';
import 'album_shelf.dart';

class AlbumsView extends ConsumerWidget {
  const AlbumsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shelf = ref.watch(shelfProvider).value ?? const [];
    final recent = ref.watch(recentAlbumsProvider).value ?? const [];
    final albums = ref.watch(albumsProvider).value;
    if (albums == null) return const LoadingView();
    return CustomScrollView(
      key: const PageStorageKey('albums'),
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(child: AlbumShelf(shelf)),
        // Thư viện nhỏ thì hai mục sẽ trùng nhau, chỉ cần hiện một.
        if (albums.length > recent.length) ...[
          const SliverToBoxAdapter(
            child: SectionTitle(AppStrings.recentlyAdded),
          ),
          AlbumGrid(recent.take(6).toList()),
        ],
        const SliverToBoxAdapter(child: SectionTitle(AppStrings.allAlbums)),
        AlbumGrid(albums),
        const SliverToBoxAdapter(child: SizedBox(height: 16)),
      ],
    );
  }
}
