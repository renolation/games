import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: () {
              final state = ref.read(runProvider);
              run.gainXp(state.xpNeeded - state.xp);
            },
            child: const Text('[Lên cấp]'),
          ),
          TextButton(onPressed: run.die, child: const Text('[Gục ngã]')),
          TextButton(onPressed: run.win, child: const Text('[Thắng]')),
        ],
      ),
    );
  }
}
