import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../features/favourites/favourites_di.dart';
import '../../features/library/domain/entities/media_key.dart';
import '../messages.dart';

class FavouriteButton extends ConsumerWidget {
  const FavouriteButton(this.trackKey, {super.key, this.messageContext});

  final MediaKey trackKey;

  /// Nơi hiện lời báo lỗi. Truyền vào khi nút nằm trong tấm trượt, vì tấm đó
  /// có thể đã đóng lúc server trả lời.
  final BuildContext? messageContext;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFavourite = ref.watch(isFavouriteProvider(trackKey));
    final repository = ref.read(favouriteRepositoryProvider);
    return IconButton(
      onPressed: () => unawaited(
        runWithMessage(
          messageContext ?? context,
          () => repository.setFavourite(trackKey, isFavourite: !isFavourite),
        ),
      ),
      tooltip: isFavourite
          ? AppStrings.removeFavourite
          : AppStrings.addFavourite,
      color: isFavourite ? context.colors.accent : null,
      icon: Icon(
        isFavourite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
      ),
    );
  }
}
