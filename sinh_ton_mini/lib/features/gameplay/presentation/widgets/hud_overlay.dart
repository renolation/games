import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/formatters.dart';
import '../providers/run_notifier.dart';
import 'debug_phase_bar.dart';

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
                      _Bar(
                        value: run.hp / run.maxHp,
                        color: AppColors.danger,
                        height: 14,
                      ),
                      const SizedBox(height: 6),
                      _Bar(
                        value: run.xpProgress,
                        color: AppColors.xp,
                        height: 10,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        AppStrings.hudStatus(
                          run.hp,
                          run.maxHp,
                          run.level,
                          run.kills,
                        ),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 24),
                SizedBox(
                  height: 44,
                  child: Center(
                    child: Text(
                      formatClock(run.secondsLeft),
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _PauseButton(onPressed: ref.read(runProvider.notifier).pause),
              ],
            ),
            const Spacer(),
            // Bản debug có nút mở nhanh các màn sau mà không phải chơi tới đó.
            if (kDebugMode) const DebugPhaseBar(),
          ],
        ),
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.color, required this.height});

  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return LinearProgressIndicator(
      value: value,
      minHeight: height,
      color: color,
      backgroundColor: color.withValues(alpha: 0.2),
      borderRadius: BorderRadius.circular(height / 2),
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
