import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../providers/run_notifier.dart';

class BossHpBar extends ConsumerWidget {
  const BossHpBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hp = ref.watch(runProvider.select((run) => run.bossHp));
    final maxHp = ref.watch(runProvider.select((run) => run.map.bossHp));
    final mapIndex = ref.watch(runProvider.select((run) => run.mapIndex));
    final name = AppStrings.bossNameUpper(mapIndex);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          Text(
            name,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: hp / maxHp,
            semanticsLabel: name,
            minHeight: 14,
            color: AppColors.videoBorder,
            backgroundColor: AppColors.bossHpTrack,
            borderRadius: BorderRadius.circular(7),
          ),
        ],
      ),
    );
  }
}
