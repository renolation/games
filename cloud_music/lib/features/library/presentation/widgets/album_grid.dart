import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../shared/widgets/cover_art.dart';
import '../../../../shared/widgets/layout.dart';
import '../../domain/entities/album.dart';
import 'artist_label.dart';

class AlbumGrid extends StatelessWidget {
  const AlbumGrid(this.albums, {super.key, this.showYear = false});

  final List<Album> albums;

  /// Hiện năm thay cho tên ca sĩ, dùng trong màn của một ca sĩ.
  final bool showYear;

  static const _gap = 12.0;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width - screenPadding * 2;
    final columns = (width / 140).floor().clamp(3, 6);
    final cell = (width - _gap * (columns - 1)) / columns;
    final textHeight = MediaQuery.textScalerOf(context).scale(38) + 8;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: screenPadding),
      sliver: SliverGrid.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: columns,
          crossAxisSpacing: _gap,
          mainAxisSpacing: _gap,
          mainAxisExtent: cell + textHeight,
        ),
        itemCount: albums.length,
        itemBuilder: (context, index) => _AlbumTile(
          albums[index],
          subtitle: showYear
              ? '${albums[index].year ?? ''}'
              : artistLabel(albums[index].artist),
        ),
      ),
    );
  }
}

class _AlbumTile extends StatelessWidget {
  const _AlbumTile(this.album, {required this.subtitle});

  final Album album;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: () => unawaited(
        Navigator.of(context).pushNamed(AppRoutes.album, arguments: album.key),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CoverArt(album.cover, radius: 6),
          const SizedBox(height: 6),
          Text(
            album.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.titleMedium?.copyWith(fontSize: 14),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodyMedium?.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}
