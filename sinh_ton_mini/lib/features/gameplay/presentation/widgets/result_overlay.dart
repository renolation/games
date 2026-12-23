import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../../ads/ads_di.dart';
import '../../../progression/progression_di.dart';
import '../providers/run_notifier.dart';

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
    // Lần xin đồng ý lúc mở app có thể đã lỗi vì mất mạng; ở trang chủ thử lại
    // được mà không chen vào ván chơi.
    unawaited(ref.read(adServiceProvider).start());
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final adReady = ref.watch(
      adStatusProvider.select((status) => status.rewardedReady),
    );
    final run = ref.watch(runProvider);
    final notifier = ref.read(runProvider.notifier);
    return ColoredBox(
      color: AppColors.background,
      child: MenuLayout(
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
          const SizedBox(height: 48),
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
            const SizedBox(height: 28),
          ],
          MenuButton(
            label: AppStrings.playAgain,
            isPrimary: true,
            onPressed: () => _leave(notifier.restart),
          ),
          const SizedBox(height: 20),
          MenuButton(label: AppStrings.home, onPressed: () => _leave(_goHome)),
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
