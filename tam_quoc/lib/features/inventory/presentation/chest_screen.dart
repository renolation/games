import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/entities/reward.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../inventory_di.dart';
import 'widgets/use_popups.dart';

/// Kết quả mở rương. Đồ đã vào túi từ trước.
class ChestScreen extends ConsumerStatefulWidget {
  const ChestScreen(this.opened, {super.key});

  final OpenedChests opened;

  @override
  ConsumerState<ChestScreen> createState() => _ChestScreenState();
}

class _ChestScreenState extends ConsumerState<ChestScreen> {
  @override
  void initState() {
    super.initState();
    ref.read(gameAudioProvider).play(SoundEffect.reward);
  }

  @override
  Widget build(BuildContext context) {
    final (:chest, :count, :reward) = widget.opened;
    final left = ref.watch(bagProvider).countOf(chest);
    final again = left < count ? left : count;
    return GameScaffold(
      background: GameBackground.night,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const SizedBox(height: 16),
            Text(
              AppStrings.got,
              style: AppTextStyles.display(
                42,
                color: AppColors.textSelected,
              ).copyWith(shadows: AppTextStyles.inkOutline),
            ),
            Expanded(
              child: Center(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Color(0x80F0C36A), blurRadius: 60),
                    ],
                  ),
                  child: GameIconView(ItemLook.iconOf(chest), size: 150),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 330),
              child: PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: RewardTiles(
                    ref.watch(rewardTilesProvider)(_tidy(reward)),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (again > 0) ...[
                  GameButton(
                    AppStrings.openMore(again),
                    style: GameButtonStyle.teal,
                    width: 150,
                    onPressed: () => openChests(
                      context,
                      ref,
                      chest,
                      again,
                      replacesScreen: true,
                    ),
                  ),
                  const SizedBox(width: 14),
                ],
                CoachTarget(
                  'chest.keep',
                  child: GameButton(
                    AppStrings.keep,
                    width: 170,
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  /// Đồ mạnh đứng trước, cùng loại nằm cạnh nhau.
  static Reward _tidy(Reward reward) => Reward(
    resources: reward.resources,
    items: reward.items,
    shards: reward.shards,
    gear: [...reward.gear]
      ..sort((a, b) {
        final byTier = b.split('_').last.compareTo(a.split('_').last);
        return byTier != 0 ? byTier : a.compareTo(b);
      }),
  );
}
