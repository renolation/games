import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/auto_playlist.dart';

extension AutoPlaylistStyle on AutoPlaylist {
  String get title => switch (this) {
    AutoPlaylist.favourites => AppStrings.favourites,
    AutoPlaylist.recentlyAdded => AppStrings.recentlyAdded,
    AutoPlaylist.mostPlayed => AppStrings.mostPlayed,
    AutoPlaylist.notPlayedLately => AppStrings.notPlayedLately,
  };

  IconData get icon => switch (this) {
    AutoPlaylist.favourites => Icons.favorite_border_rounded,
    AutoPlaylist.recentlyAdded => Icons.add_box_outlined,
    AutoPlaylist.mostPlayed => Icons.bar_chart_rounded,
    AutoPlaylist.notPlayedLately => Icons.history_rounded,
  };

  String get emptyText => switch (this) {
    AutoPlaylist.favourites => AppStrings.emptyFavourites,
    AutoPlaylist.recentlyAdded => AppStrings.emptyRecentlyAdded,
    AutoPlaylist.mostPlayed => AppStrings.emptyMostPlayed,
    AutoPlaylist.notPlayedLately => AppStrings.emptyNotPlayedLately,
  };

  /// Màu nền và màu chữ của ô.
  (Color, Color) colorsOf(AppColors colors) => switch (this) {
    AutoPlaylist.favourites => (colors.accent, colors.onAccent),
    AutoPlaylist.recentlyAdded => (colors.tileAmber, colors.onTileAmber),
    AutoPlaylist.mostPlayed => (colors.tileNavy, colors.onTileDeep),
    AutoPlaylist.notPlayedLately => (colors.tileGreen, colors.onTileDeep),
  };
}
