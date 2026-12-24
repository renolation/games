import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../domain/balance.dart';
import '../../domain/wave.dart';
import '../providers/run_notifier.dart';
import 'boss_hp_bar.dart';
import 'debug_phase_bar.dart';
import 'gem_pill.dart';

class HudOverlay extends ConsumerWidget {
  const HudOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(runProvider);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _HpBar(run.hp / run.maxHp),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.hudHp(run.hp, run.maxHp),
                        style: const TextStyle(fontSize: 13),
                      ),
                      const SizedBox(height: 4),
                      GemPill(run.wallet.gems),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const _WaveClock(),
                const SizedBox(width: 8),
                Expanded(
                  child: Align(
                    alignment: Alignment.topRight,
                    child: _PauseButton(
                      onPressed: ref.read(runProvider.notifier).pause,
                    ),
                  ),
                ),
              ],
            ),
            if (Wave(run.wave).isBoss) ...[
              const SizedBox(height: 4),
              const BossHpBar(),
            ],
            // Bản debug có nút mở nhanh các màn sau mà không phải chơi tới đó.
            if (kDebugMode) const Expanded(child: DebugPhaseBar()),
          ],
        ),
      ),
    );
  }
}

/// Đồng hồ và số đợt ở giữa mép trên.
class _WaveClock extends ConsumerWidget {
  const _WaveClock();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (seconds, wave) = ref.watch(
      runProvider.select((run) => (run.secondsLeft, run.wave)),
    );
    return Column(
      children: [
        Text(
          '$seconds',
          style: const TextStyle(
            fontSize: 34,
            height: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          AppStrings.waveOf(wave, Balance.waveCount),
          style: const TextStyle(color: AppColors.primary, fontSize: 14),
        ),
      ],
    );
  }
}

class _HpBar extends StatelessWidget {
  const _HpBar(this.value);

  final double value;

  @override
  Widget build(BuildContext context) {
    return LinearProgressIndicator(
      value: value,
      minHeight: 16,
      color: AppColors.danger,
      backgroundColor: AppColors.hpTrack,
      borderRadius: BorderRadius.circular(8),
    );
  }
}

class _PauseButton extends StatelessWidget {
  const _PauseButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 44,
      child: IconButton(
        onPressed: onPressed,
        tooltip: AppStrings.pauseTooltip,
        padding: EdgeInsets.zero,
        icon: const Icon(Icons.pause_rounded, color: AppColors.text),
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: AppColors.border, width: 2),
          ),
        ),
      ),
    );
  }
}
