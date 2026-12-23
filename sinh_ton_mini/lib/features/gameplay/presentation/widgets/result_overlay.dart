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
import '../providers/run_notifier.dart';
import 'new_skin_card.dart';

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
    Navigator.pop(context);
  }

  /// Thay màn chơi, để quay lại từ Kho skin thì về Trang chủ.
  void _goToSkins() {
    _retryAds();
    unawaited(Navigator.pushReplacementNamed(context, AppRoutes.skins));
  }

  /// Lần xin đồng ý lúc mở app có thể đã lỗi vì mất mạng; ra khỏi màn chơi thì
  /// thử lại được mà không chen vào ván.
  void _retryAds() => unawaited(ref.read(adServiceProvider).start());

  @override
  Widget build(BuildContext context) {
    final adReady = ref.watch(
      adStatusProvider.select((status) => status.rewardedReady),
    );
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
        // Lề dọc hẹp để thẻ skin mới còn nằm trong màn hình.
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        children: [
          const Spacer(),
          const ScreenTitle(AppStrings.finished),
          const SizedBox(height: 16),
          ScreenTitle(
            formatThousands(run.score),
            color: AppColors.text,
            fontSize: 64,
          ),
          const Text(
            AppStrings.points,
            style: TextStyle(color: AppColors.textMuted, fontSize: 15),
          ),
          const SizedBox(height: 24),
          _StatRow(AppStrings.time, formatClock(run.secondsSurvived)),
          _StatRow(AppStrings.kills, formatThousands(run.kills)),
          _StatRow(AppStrings.coinsEarned, formatThousands(run.coins)),
          _StatRow(
            AppStrings.levelChange(before, after),
            AppStrings.xpEarned(formatThousands(run.score)),
          ),
          const SizedBox(height: 24),
          if (!run.coinsDoubled && run.coins > 0 && adReady) ...[
            MenuButton(
              label: AppStrings.watchToDoubleCoins,
              subtitle: AppStrings.extraCoins(run.coins),
              isVideo: true,
              height: 72,
              onPressed: () => ref
                  .read(adCoordinatorProvider)
                  .showRewarded(onEarned: notifier.doubleCoins),
            ),
            const SizedBox(height: 20),
          ],
          MenuButton(
            label: AppStrings.playAgain,
            isPrimary: true,
            onPressed: () => _leave(notifier.restart),
          ),
          const SizedBox(height: 14),
          MenuButton(label: AppStrings.home, onPressed: () => _leave(_goHome)),
          if (newSkin != null) ...[
            const SizedBox(height: 24),
            NewSkinCard(skin: newSkin, onTap: () => _leave(_goToSkins)),
          ],
          const Spacer(flex: 2),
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
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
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
