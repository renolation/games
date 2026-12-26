import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/cover_art.dart';
import '../../../../shared/widgets/layout.dart';
import '../../domain/entities/artist.dart';
import 'artist_label.dart';

class ArtistRow extends StatelessWidget {
  const ArtistRow(this.artist, {super.key});

  final Artist artist;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: screenPadding),
    minTileHeight: 62,
    leading: CoverArt(artist.cover, dimension: 46, radius: 23),
    title: Text(
      artistLabel(artist.name),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleMedium,
    ),
    subtitle: Text(
      '${AppStrings.albumCount(artist.albumCount)}, '
      '${AppStrings.songCount(artist.songCount)}',
      style: Theme.of(context).textTheme.bodyMedium,
    ),
    trailing: Icon(
      Icons.chevron_right_rounded,
      color: context.colors.textMuted,
    ),
    onTap: () => unawaited(
      Navigator.of(context).pushNamed(AppRoutes.artist, arguments: artist),
    ),
  );
}
