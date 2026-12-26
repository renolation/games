import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/layout.dart';
import '../../domain/entities/auto_playlist.dart';
import '../../playlists_di.dart';
import 'auto_playlist_style.dart';

/// Bốn ô "Made from your library", hai ô một hàng.
class AutoPlaylistGrid extends ConsumerWidget {
  const AutoPlaylistGrid({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favourites = ref.watch(favouriteCountProvider).value;
    String subtitle(AutoPlaylist list) => switch (list) {
      AutoPlaylist.favourites =>
        favourites == null ? '' : AppStrings.songCount(favourites),
      AutoPlaylist.recentlyAdded => AppStrings.lastDays(
        AutoPlaylist.recentDays,
      ),
      AutoPlaylist.mostPlayed => AppStrings.top(AutoPlaylist.mostPlayedLimit),
      AutoPlaylist.notPlayedLately => AppStrings.overSixMonths,
    };
    const lists = AutoPlaylist.values;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: screenPadding),
      child: Column(
        spacing: 8,
        children: [
          for (var i = 0; i < lists.length; i += 2)
            // Chữ lớn thì ô cao lên, hai ô cùng hàng vẫn bằng nhau.
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  for (final list in lists.skip(i).take(2))
                    Expanded(child: _Tile(list, subtitle(list))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile(this.list, this.subtitle);

  final AutoPlaylist list;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final (background, foreground) = list.colorsOf(context.colors);
    return Semantics(
      button: true,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => unawaited(
            Navigator.of(context)
                .pushNamed(AppRoutes.autoPlaylist, arguments: list),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 92),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(list.icon, color: foreground),
                  const SizedBox(height: 4),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        list.title,
                        style: text.titleMedium?.copyWith(
                          color: foreground,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: text.bodyMedium?.copyWith(
                          color: foreground,
                          fontSize: 13,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
