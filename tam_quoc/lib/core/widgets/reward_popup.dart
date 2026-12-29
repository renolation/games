import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../audio/game_audio.dart';
import '../constants/app_strings.dart';
import '../core_di.dart';
import 'coach_target.dart';
import 'game_button.dart';
import 'game_popup.dart';
import 'item_tile.dart';
import 'reward_tiles.dart';

/// Báo quà vừa nhận. Quà đã vào túi trước khi mở cửa sổ này.
Future<void> showRewards(
  BuildContext context, {
  required List<TileData> tiles,
  String title = AppStrings.rewards,
  String? message,
  String button = AppStrings.done,
}) {
  ProviderScope.containerOf(
    context,
    listen: false,
  ).read(gameAudioProvider).play(SoundEffect.reward);
  return showGamePopup<void>(
    context,
    title: title,
    builder: (_) => Column(
      children: [
        if (message != null) ...[
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 14),
        ],
        RewardTiles(tiles),
      ],
    ),
    actions: (context) => [
      CoachTarget(
        'rewards.done',
        child: GameButton(
          button,
          width: 180,
          onPressed: () => Navigator.pop(context),
        ),
      ),
    ],
  );
}
