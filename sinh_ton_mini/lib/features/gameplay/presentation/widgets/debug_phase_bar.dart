import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/balance.dart';
import '../providers/run_notifier.dart';

/// Công cụ cho người phát triển, chỉ có ở bản debug.
class DebugPhaseBar extends ConsumerWidget {
  const DebugPhaseBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.read(runProvider.notifier);
    return Align(
      alignment: Alignment.bottomRight,
      // Xếp dọc bên phải để không che cần ảo.
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed: () {
                final wallet = ref.read(runProvider).wallet;
                run.collectGems(wallet.xpNeeded - wallet.xp);
              },
              child: const Text('[Lên cấp]'),
            ),
            TextButton(
              onPressed: () => run.debugClearWave(ref.read(runProvider).wave),
              child: const Text('[Xong đợt]'),
            ),
            TextButton(
              onPressed: () => run.debugClearWave(Balance.waveCount - 1),
              child: const Text('[Tới trùm]'),
            ),
            TextButton(onPressed: run.die, child: const Text('[Gục ngã]')),
            TextButton(onPressed: run.win, child: const Text('[Thắng]')),
          ],
        ),
      ),
    );
  }
}
