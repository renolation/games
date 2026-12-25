import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../../ads/ads_di.dart';
import '../../../progression/domain/entities/player_level.dart';
import '../../../progression/domain/entities/skin.dart';
import '../../../progression/progression_di.dart';
import '../../domain/balance.dart';
import '../../domain/entities/run_state.dart';
import '../providers/resume_request_provider.dart';
import '../providers/run_notifier.dart';
import 'loadout_text.dart';
import 'new_skin_card.dart';
import 'reward_button.dart';
import 'tier_tile.dart';

class ResultOverlay extends ConsumerStatefulWidget {
  const ResultOverlay({super.key});

  @override
  ConsumerState<ResultOverlay> createState() => _ResultOverlayState();
}

class _ResultOverlayState extends ConsumerState<ResultOverlay> {
  bool _isLeaving = false;

  /// Rời màn kết quả, có thể qua một quảng cáo xen kẽ. Bấm lặp trong lúc chờ
  /// bị bỏ qua để không đi tiếp hai lần.
  Future<void> _leave(VoidCallback goOn) async {
    if (_isLeaving) return;
    _isLeaving = true;
    await ref
        .read(adCoordinatorProvider)
        .maybeShowInterstitial(
          completedRuns: ref
              .read(progressRepositoryProvider)
              .current
              .completedRuns,
          usedRewardedAd: ref.read(runProvider).usedRewardedAd,
        );
    if (!mounted) return;
    _isLeaving = false;
    goOn();
  }

  void _goHome() {
    _retryAds();
    ref.read(resumeRequestProvider.notifier).clear();
    Navigator.pop(context);
  }

  /// Thay màn chơi, để quay lại từ Chọn nhân vật thì về Trang chủ.
  void _goToCharacters() {
    _retryAds();
    ref.read(resumeRequestProvider.notifier).clear();
    unawaited(Navigator.pushReplacementNamed(context, AppRoutes.characters));
  }

  /// Lần xin đồng ý lúc mở app có thể đã lỗi vì mất mạng; ra khỏi màn chơi thì
  /// thử lại được mà không chen vào ván.
  void _retryAds() => unawaited(ref.read(adServiceProvider).start());

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(runProvider);
    final notifier = ref.read(runProvider.notifier);
    // Điểm của ván đã được cộng vào tổng XP ngay khi ván kết thúc.
    final totalXp = ref.read(progressRepositoryProvider).current.totalXp;
    final before = PlayerLevel.fromTotalXp(totalXp - run.score).level;
    final after = PlayerLevel.fromTotalXp(totalXp).level;
    final newSkin = Skin.newlyUnlocked(before: before, after: after);
    return ColoredBox(
      color: AppColors.background,
      child: MenuLayout(
        // Lề dọc hẹp để thẻ nhân vật mới còn nằm trong màn hình.
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          const Spacer(),
          _EndingTitle(run),
          ScreenTitle(
            formatThousands(run.score),
            color: AppColors.text,
            fontSize: 60,
          ),
          const Text(
            AppStrings.points,
            style: TextStyle(color: AppColors.textMuted, fontSize: 15),
          ),
          const SizedBox(height: 8),
          _StatRow(
            AppStrings.waveReached,
            AppStrings.waveCount(run.wave, Balance.waveCount),
          ),
          _StatRow(AppStrings.kills, formatThousands(run.kills)),
          _StatRow(
            AppStrings.coinsEarned,
            formatThousands(run.coins + run.videoCoins),
          ),
          _StatRow(
            AppStrings.levelChange(before, after),
            AppStrings.xpEarned(formatThousands(run.score)),
          ),
          const SizedBox(height: 14),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              AppStrings.finalWeapons,
              style: TextStyle(color: AppColors.textMuted, fontSize: 14),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final weapon in run.loadout.weapons)
                  TierTile(
                    icon: weapon.type,
                    label: weapon.nameWithTier,
                    tier: weapon.tier,
                    size: 46,
                  ),
              ],
            ),
          ),
          if (run.unlockedNewMap) ...[
            const SizedBox(height: 14),
            _NewMapBanner(AppStrings.mapName(run.mapIndex + 1)),
          ],
          if (newSkin != null) ...[
            const SizedBox(height: 14),
            NewSkinCard(skin: newSkin, onTap: () => _leave(_goToCharacters)),
          ],
          const SizedBox(height: 20),
          RewardButton(
            label: AppStrings.watchForCoins(Balance.videoCoins),
            subtitle: AppStrings.unlimitedVideos,
            height: 72,
            onEarned: notifier.collectVideoCoins,
          ),
          const SizedBox(height: 14),
          MenuButton(
            label: AppStrings.playAgain,
            isPrimary: true,
            height: 64,
            onPressed: () => _leave(_goToCharacters),
          ),
          const SizedBox(height: 14),
          MenuButton(label: AppStrings.home, onPressed: () => _leave(_goHome)),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}

/// Cho biết ván kết thúc vì sao.
class _EndingTitle extends StatelessWidget {
  const _EndingTitle(this.run);

  final RunState run;

  @override
  Widget build(BuildContext context) {
    final wave = run.wave;
    const total = Balance.waveCount;
    final (title, detail, color) = switch (run.ending) {
      RunEnding.won => (
        AppStrings.wonTitle,
        AppStrings.wonDetail(AppStrings.bossName(run.mapIndex)),
        AppColors.primary,
      ),
      RunEnding.died => (
        AppStrings.diedTitle,
        AppStrings.diedDetail(wave, total),
        AppColors.danger,
      ),
      RunEnding.timeUp => (
        AppStrings.timeUpTitle,
        AppStrings.timeUpDetail(AppStrings.bossName(run.mapIndex)),
        AppColors.danger,
      ),
      RunEnding.abandoned || null => (
        AppStrings.abandonedTitle,
        AppStrings.abandonedDetail(wave, total),
        AppColors.text,
      ),
    };
    return Column(
      children: [
        ScreenTitle(title, color: color),
        Text(
          detail,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.textMuted, fontSize: 16),
        ),
      ],
    );
  }
}

/// Báo đã mở một bản đồ mới sau khi hạ trùm bản đồ.
class _NewMapBanner extends StatelessWidget {
  const _NewMapBanner(this.mapName);

  final String mapName;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            AppStrings.mapUnlockedTitle,
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            AppStrings.mapUnlocked(mapName),
            style: const TextStyle(color: AppColors.text, fontSize: 16),
          ),
        ],
      ),
    );
  }
}

class _StatRow extends StatelessWidget {
  const _StatRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 17))),
          Text(
            value,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
