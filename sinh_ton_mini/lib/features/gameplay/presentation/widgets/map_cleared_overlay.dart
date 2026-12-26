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
import '../../../../core/widgets/star_row.dart';
import '../../../ads/ads_di.dart';
import '../../../progression/domain/entities/player_level.dart';
import '../../../progression/domain/entities/skin.dart';
import '../../../progression/progression_di.dart';
import '../../domain/balance.dart';
import '../../domain/entities/run_state.dart';
import '../providers/resume_request_provider.dart';
import '../providers/run_notifier.dart';
import '../providers/selected_map_provider.dart';
import 'new_skin_card.dart';
import 'result_overlay.dart';
import 'reward_button.dart';

/// Chọn màn kết thúc: thắng một bản đồ thì hiện "Xong map", còn lại dùng màn
/// Kết quả thường (Gục ngã, Hết giờ, Kết thúc).
class FinishedOverlay extends ConsumerWidget {
  const FinishedOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final won = ref.watch(
      runProvider.select((run) => run.ending == RunEnding.won),
    );
    return won ? const MapClearedOverlay() : const ResultOverlay();
  }
}

/// Màn "Xong map" sau khi hạ trùm màn 10 của một bản đồ: mừng chiến thắng, báo
/// bản đồ mới mở, xu và XP nhận được, rồi sang bản đồ kế.
class MapClearedOverlay extends ConsumerStatefulWidget {
  const MapClearedOverlay({super.key});

  @override
  ConsumerState<MapClearedOverlay> createState() => _MapClearedOverlayState();
}

class _MapClearedOverlayState extends ConsumerState<MapClearedOverlay> {
  bool _isLeaving = false;

  /// Rời màn, có thể qua một quảng cáo xen kẽ. Bấm lặp trong lúc chờ bị bỏ qua.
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

  /// Lần xin đồng ý lúc mở app có thể đã lỗi vì mất mạng; ra khỏi màn chơi thì
  /// thử lại được mà không chen vào ván.
  void _retryAds() => unawaited(ref.read(adServiceProvider).start());

  void _goToMaps(int selected) {
    _retryAds();
    ref.read(resumeRequestProvider.notifier).clear();
    ref.read(selectedMapProvider.notifier).pick(selected);
    unawaited(Navigator.pushReplacementNamed(context, AppRoutes.maps));
  }

  void _goHome() {
    _retryAds();
    ref.read(resumeRequestProvider.notifier).clear();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(runProvider);
    final notifier = ref.read(runProvider.notifier);
    final currentProgress = ref.read(progressRepositoryProvider).current;
    final skin = currentProgress.skin;
    final totalXp = currentProgress.totalXp;
    final mapMask = currentProgress.starsMaskOf(run.mapIndex);
    final before = PlayerLevel.fromTotalXp(totalXp - run.score).level;
    final after = PlayerLevel.fromTotalXp(totalXp).level;
    final newSkin = Skin.newlyUnlocked(before: before, after: after);
    final hasNext = run.mapIndex + 1 < Balance.mapCount;
    return ColoredBox(
      color: AppColors.background,
      child: MenuLayout(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          const Spacer(),
          ScreenTitle(AppStrings.mapClearedTitle(run.mapIndex + 1)),
          const SizedBox(height: 4),
          Text(
            AppStrings.wonDetail(AppStrings.bossName(run.mapIndex)),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 16),
          ),
          const SizedBox(height: 10),
          Image.asset(skin.characterAsset, height: 140),
          const SizedBox(height: 12),
          _StarPanel(fullMask: mapMask, newMask: run.newStarMask),
          if (run.unlockedNewMap) ...[
            const SizedBox(height: 12),
            _NewMapBanner(AppStrings.mapName(run.mapIndex + 1)),
          ],
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            decoration: BoxDecoration(
              color: AppColors.card,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                _RewardRow(
                  AppStrings.coinsEarned,
                  '+${formatThousands(run.coins + run.videoCoins)}',
                  AppColors.primary,
                ),
                _RewardRow(
                  AppStrings.xpLabel,
                  '+${formatThousands(run.score)}',
                  AppColors.xp,
                  isLast: true,
                ),
              ],
            ),
          ),
          if (newSkin != null) ...[
            const SizedBox(height: 14),
            NewSkinCard(
              skin: newSkin,
              onTap: () => _leave(
                () => unawaited(
                  Navigator.pushReplacementNamed(context, AppRoutes.characters),
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          RewardButton(
            label: AppStrings.watchForCoins(Balance.videoCoins),
            subtitle: AppStrings.unlimitedVideos,
            height: 72,
            onEarned: notifier.collectVideoCoins,
          ),
          const SizedBox(height: 14),
          MenuButton(
            label: hasNext
                ? AppStrings.goToMap(AppStrings.mapName(run.mapIndex + 1))
                : AppStrings.backToMaps,
            isPrimary: true,
            height: 64,
            onPressed: () => _leave(
              () => _goToMaps(hasNext ? run.mapIndex + 1 : run.mapIndex),
            ),
          ),
          const SizedBox(height: 14),
          MenuButton(label: AppStrings.home, onPressed: () => _leave(_goHome)),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}

/// Ba sao của bản đồ vừa thắng: hàng sao ở trên, ba dòng trạng thái ở dưới.
class _StarPanel extends StatelessWidget {
  const _StarPanel({required this.fullMask, required this.newMask});

  final int fullMask;
  final int newMask;

  @override
  Widget build(BuildContext context) {
    final hadBefore = fullMask & ~newMask;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Center(
            child: StarRow(mask: fullMask, newMask: newMask, size: 30),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < Balance.mapStarCount; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _StarStatusRow(
              name: AppStrings.starName(i),
              isNew: newMask & (1 << i) != 0,
              hadBefore: hadBefore & (1 << i) != 0,
              reward: Balance.starRewards[i],
            ),
          ],
        ],
      ),
    );
  }
}

class _StarStatusRow extends StatelessWidget {
  const _StarStatusRow({
    required this.name,
    required this.isNew,
    required this.hadBefore,
    required this.reward,
  });

  final String name;
  final bool isNew;
  final bool hadBefore;
  final int reward;

  @override
  Widget build(BuildContext context) {
    final (status, color) = isNew
        ? (AppStrings.starNew(reward), AppColors.plus)
        : hadBefore
        ? (AppStrings.starHadBefore, AppColors.textMuted)
        : (AppStrings.starMissed, AppColors.textDim);
    return Row(
      children: [
        Icon(
          (isNew || hadBefore) ? Icons.star_rounded : Icons.star_border_rounded,
          size: 18,
          color: isNew
              ? AppColors.plus
              : hadBefore
              ? AppColors.primary
              : AppColors.border,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            name,
            maxLines: 2,
            style: const TextStyle(color: AppColors.text, fontSize: 14),
          ),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            status,
            textAlign: TextAlign.right,
            maxLines: 2,
            style: TextStyle(
              color: color,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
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

class _RewardRow extends StatelessWidget {
  const _RewardRow(
    this.label,
    this.value,
    this.valueColor, {
    this.isLast = false,
  });

  final String label;
  final String value;
  final Color valueColor;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : const Border(bottom: BorderSide(color: AppColors.line)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 16),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 19,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
