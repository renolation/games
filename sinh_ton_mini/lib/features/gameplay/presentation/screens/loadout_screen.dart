import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../domain/balance.dart';
import '../../domain/entities/loadout.dart';
import '../../domain/entities/stat_type.dart';
import '../../domain/entities/weapon.dart';
import '../providers/run_notifier.dart';
import '../widgets/loadout_text.dart';
import '../widgets/stat_format.dart';
import '../widgets/tier_tile.dart';

/// Mười hai chỉ số, các bộ vũ khí và đồ đang mang.
class LoadoutScreen extends ConsumerWidget {
  const LoadoutScreen({super.key});

  static void open(BuildContext context) => unawaited(
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const LoadoutScreen()),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loadout = ref.watch(runProvider.select((run) => run.loadout));
    const heading = TextStyle(fontSize: 16, fontWeight: FontWeight.w700);
    return Scaffold(
      body: MenuLayout(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          const ScreenTitle(AppStrings.statsTitle, fontSize: 28),
          const SizedBox(height: 10),
          for (final stat in StatType.values) _StatRow(loadout, stat),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.panel,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(AppStrings.setsTitle, style: heading),
                for (final group in WeaponGroup.values)
                  if (loadout.countOf(group) > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        _describeSet(loadout, group),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              AppStrings.carriedItems(loadout.items.length),
              style: heading,
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in loadout.items)
                  TierTile(
                    icon: item.type,
                    label: AppStrings.nameWithTier(item.name, item.tier.index),
                    tier: item.tier,
                    size: 54,
                  ),
              ],
            ),
          ),
          const Spacer(),
          const SizedBox(height: 16),
          MenuButton(
            label: AppStrings.backToShop,
            isPrimary: true,
            height: 64,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  /// "Súng 2/6 · +5% tầm bắn" khi đã có thưởng, "Phép 1/6 · đủ 2 món: ..." khi
  /// chưa.
  static String _describeSet(Loadout loadout, WeaponGroup group) {
    final name = AppStrings.weaponGroup(group.name);
    final count = AppStrings.setCount(
      name,
      loadout.countOf(group),
      Balance.weaponSlots,
    );
    String bonus(double amount) => switch (group) {
      WeaponGroup.gun => _bonus(StatType.range, amount),
      WeaponGroup.thrown => _bonus(StatType.crit, amount),
      WeaponGroup.melee => _bonus(StatType.armor, amount),
      WeaponGroup.magic =>
        '${formatStatChange(StatType.damage, amount)} '
            '${AppStrings.groupDamage(name)}',
    };
    final active = loadout.setBonus(group);
    if (active > 0) return '$count · ${bonus(active)}';
    final next = Balance.setBonuses[group]!.entries.first;
    return '$count · ${AppStrings.setNext(next.key, bonus(next.value))}';
  }

  static String _bonus(StatType stat, double amount) =>
      '${formatStatChange(stat, amount)} '
      '${AppStrings.statName(stat.name).toLowerCase()}';
}

class _StatRow extends StatelessWidget {
  const _StatRow(this.loadout, this.stat);

  final Loadout loadout;
  final StatType stat;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          GameIcon(stat, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              AppStrings.statName(stat.name),
              style: const TextStyle(fontSize: 15),
            ),
          ),
          Text(
            describeStat(loadout.stats, stat),
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
