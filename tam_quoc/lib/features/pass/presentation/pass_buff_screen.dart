import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../../inventory/inventory_di.dart';
import '../domain/entities/pass_buff.dart';
import '../pass_di.dart';

/// Chọn một trong ba bùa.
class PassBuffScreen extends ConsumerStatefulWidget {
  const PassBuffScreen({super.key});

  @override
  ConsumerState<PassBuffScreen> createState() => _PassBuffScreenState();
}

class _PassBuffScreenState extends ConsumerState<PassBuffScreen> {
  String? _picked;

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(passRunProvider);
    final rules = ref.watch(passRulesProvider);
    final offer = run?.offer ?? const <String>[];
    final picked = offer.contains(_picked) ? _picked : offer.firstOrNull;
    final light = AppTextStyles.body.copyWith(
      color: AppColors.textOnDark,
      shadows: AppTextStyles.inkOutline,
    );
    return GameScaffold(
      background: GameBackground.night,
      shade: const BoxDecoration(color: Color(0x99101C1C)),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Text(
                      AppStrings.passChooseBuff,
                      style: AppTextStyles.display(
                        36,
                        color: const Color(0xFFFFE6AE),
                      ).copyWith(shadows: AppTextStyles.inkOutline),
                    ),
                    Text(AppStrings.passBuffLasts, style: light),
                    const SizedBox(height: 14),
                    // Đang chọn bùa ở đầu một quan: vừa hạ trùm quan trước.
                    if (run != null && run.pass > 0 && run.path.isEmpty) ...[
                      Text(
                        AppStrings.passCleared(rules.stages[run.pass - 1].name),
                        style: light,
                      ),
                      const SizedBox(height: 8),
                      RewardTiles(
                        ref.watch(rewardTilesProvider)(
                          rules.stages[run.pass - 1].gift,
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    CoachTarget(
                      'pass.buffs',
                      child: Column(
                        children: [
                          for (final id in offer)
                            if (rules.buffs[id] case final buff?)
                              _BuffCard(
                                buff: buff,
                                level: (run!.buffs[id] ?? 0) + 1,
                                isPicked: id == picked,
                                onTap: () => setState(() => _picked = id),
                              ),
                        ],
                      ),
                    ),
                    Text(
                      AppStrings.passRerolls(run?.rerolls ?? 0),
                      style: light,
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                GameButton(
                  AppStrings.change,
                  style: GameButtonStyle.teal,
                  width: 110,
                  onPressed: (run?.rerolls ?? 0) == 0
                      ? null
                      : ref.read(passControllerProvider).reroll,
                ),
                const SizedBox(width: 16),
                CoachTarget(
                  'pass.take',
                  child: GameButton(
                    AppStrings.passTakeBuff,
                    width: 166,
                    onPressed: () {
                      if (picked != null) {
                        ref.read(passControllerProvider).takeBuff(picked);
                      }
                      Navigator.pop(context);
                    },
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BuffCard extends StatelessWidget {
  const _BuffCard({
    required this.buff,
    required this.level,
    required this.isPicked,
    required this.onTap,
  });

  final PassBuff buff;
  final int level;
  final bool isPicked;
  final VoidCallback onTap;

  static const _colors = {
    BuffTier.common: Color(0xFF2F5D86),
    BuffTier.rare: Color(0xFF6F4C93),
    BuffTier.epic: Color(0xFFB9762B),
  };

  @override
  Widget build(BuildContext context) {
    final name = AppStrings.passBuffLevel(buff.name, level);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GameTap(
        onTap: onTap,
        selected: isPicked,
        label: '$name, ${buff.textAt(level)}',
        child: Container(
          constraints: const BoxConstraints(minHeight: 126),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFEFE4C6),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(
              color: isPicked ? AppColors.red : const Color(0xFF7A5A2A),
              width: isPicked ? 4 : 2,
            ),
          ),
          child: Row(
            children: [
              ItemTile(
                icon: GameIcon.values.byName(buff.icon),
                name: name,
                quantity: '',
                color: _colors[buff.tier]!,
                size: 72,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: AppTextStyles.display(23)),
                    Text(
                      AppStrings.passTier(buff.tier.index),
                      style: AppTextStyles.body.copyWith(color: AppColors.red),
                    ),
                    Text(buff.textAt(level), style: AppTextStyles.body),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
