import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/back_title_bar.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../ads/ads_di.dart';
import '../../../gameplay/domain/balance.dart';
import '../../../progression/presentation/providers/progress_notifier.dart';
import '../../domain/daily_quest.dart';
import '../providers/dailies_notifier.dart';

/// Màn Nhiệm vụ hôm nay: ba việc (Dễ, Vừa, Khó), rương ngày và bộ đếm xu.
class DailyQuestsScreen extends ConsumerWidget {
  const DailyQuestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dailies = ref.watch(dailiesProvider);
    final coins = ref.watch(progressProvider.select((p) => p.coins));
    final notifier = ref.read(dailiesProvider.notifier);
    return Scaffold(
      body: MenuLayout(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          const BackTitleBar(AppStrings.dailyQuestsTitle),
          const SizedBox(height: 4),
          _CoinCounter(coins),
          const SizedBox(height: 8),
          Text(
            AppStrings.newQuestsIn(
              _formatRemaining(notifier.timeUntilRollover),
            ),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < dailies.quests.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _QuestCard(
              quest: dailies.quests[i],
              onClaim: () => notifier.claimQuest(i),
            ),
          ],
          const SizedBox(height: 18),
          _ChestCard(
            available: dailies.chestAvailable,
            claimed: dailies.chestClaimed,
            onClaim: () => notifier.claimChest(withVideo: false),
            onClaimVideo: () => notifier.claimChest(withVideo: true),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  static String _formatRemaining(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    return '${h}h ${m.toString().padLeft(2, '0')}m';
  }
}

class _CoinCounter extends StatelessWidget {
  const _CoinCounter(this.coins);

  final int coins;

  @override
  Widget build(BuildContext context) {
    return Text(
      AppStrings.coinCount(formatThousands(coins)),
      style: const TextStyle(
        color: AppColors.primary,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _QuestCard extends StatelessWidget {
  const _QuestCard({required this.quest, required this.onClaim});

  final DailyQuest quest;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final id = quest.type.name;
    final target = quest.type.target;
    final ratio = (quest.progress / target).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: quest.claimable ? AppColors.primary : AppColors.border,
          width: quest.claimable ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _GroupTag(quest.type.group),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.questTitle(id),
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                AppStrings.questReward(quest.type.reward),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            AppStrings.questGoal(id, target),
            style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 8,
                    backgroundColor: AppColors.line,
                    color: quest.completed ? AppColors.plus : AppColors.xp,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                AppStrings.questProgress(quest.progress, target),
                style: const TextStyle(color: AppColors.textDim, fontSize: 13),
              ),
            ],
          ),
          if (quest.completed) ...[
            const SizedBox(height: 12),
            MenuButton(
              label: quest.claimed
                  ? AppStrings.questClaimed
                  : AppStrings.questClaim,
              isPrimary: quest.claimable,
              height: 44,
              onPressed: quest.claimable ? onClaim : null,
            ),
          ],
        ],
      ),
    );
  }
}

class _GroupTag extends StatelessWidget {
  const _GroupTag(this.group);

  final QuestGroup group;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        AppStrings.questGroupName(group.index),
        style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
      ),
    );
  }
}

class _ChestCard extends ConsumerWidget {
  const _ChestCard({
    required this.available,
    required this.claimed,
    required this.onClaim,
    required this.onClaimVideo,
  });

  final bool available;
  final bool claimed;
  final VoidCallback onClaim;
  final VoidCallback onClaimVideo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Chỉ mời xem video khi có video sẵn (hoặc đang tải), như RewardButton.
    final (videoReady, videoLoading) = ref.watch(
      adStatusProvider.select((s) => (s.rewardedReady, s.rewardedLoading)),
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: available ? AppColors.primary : AppColors.border,
          width: available ? 2 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.card_giftcard_rounded, color: AppColors.primary),
              const SizedBox(width: 8),
              Text(
                AppStrings.dailyChestTitle,
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (claimed)
            const Text(
              AppStrings.dailyChestClaimed,
              style: TextStyle(color: AppColors.textMuted, fontSize: 14),
            )
          else if (!available)
            const Text(
              AppStrings.dailyChestLocked,
              style: TextStyle(color: AppColors.textMuted, fontSize: 14),
            )
          else ...[
            MenuButton(
              label: AppStrings.dailyChestClaim(Balance.dailyChestReward),
              isPrimary: true,
              height: 52,
              onPressed: onClaim,
            ),
            if (videoReady || videoLoading) ...[
              const SizedBox(height: 10),
              MenuButton(
                label: videoReady
                    ? AppStrings.dailyChestVideo(Balance.dailyChestVideoReward)
                    : AppStrings.videoLoading,
                isVideo: true,
                height: 52,
                onPressed: videoReady
                    ? () => ref
                          .read(adCoordinatorProvider)
                          .showRewarded(onEarned: onClaimVideo)
                    : null,
              ),
            ],
          ],
        ],
      ),
    );
  }
}
