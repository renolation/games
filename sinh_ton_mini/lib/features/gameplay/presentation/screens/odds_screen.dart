import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../domain/balance.dart';
import '../../domain/entities/item.dart';
import '../../domain/entities/stat_type.dart';
import '../../domain/entities/weapon.dart';
import '../widgets/loadout_text.dart';
import '../widgets/odds_table.dart';
import '../widgets/stat_format.dart';

enum OddsTab { upgrades, shop }

/// Tỉ lệ của mọi phần thưởng ngẫu nhiên, kể cả phần thưởng từ video. Mọi con số
/// đọc thẳng từ [Balance] nên luôn khớp với lúc rút thật.
class OddsScreen extends StatelessWidget {
  const OddsScreen({required this.initialTab, super.key});

  final OddsTab initialTab;

  static void open(BuildContext context, OddsTab tab) => unawaited(
    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => OddsScreen(initialTab: tab)),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: OddsTab.values.length,
      initialIndex: initialTab.index,
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
            child: Column(
              children: [
                const ScreenTitle(AppStrings.oddsTitle, fontSize: 28),
                const TabBar(
                  indicatorColor: AppColors.primary,
                  labelColor: AppColors.primary,
                  unselectedLabelColor: AppColors.textMuted,
                  tabs: [
                    Tab(text: AppStrings.upgradesTab),
                    Tab(text: AppStrings.shopTab),
                  ],
                ),
                const Expanded(
                  child: TabBarView(children: [_UpgradesTab(), _ShopTab()]),
                ),
                const Text(
                  AppStrings.videoSameOdds,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 13),
                ),
                const SizedBox(height: 10),
                MenuButton(
                  label: AppStrings.understood,
                  isPrimary: true,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const _muted = TextStyle(color: AppColors.textMuted, fontSize: 13);
const _strong = TextStyle(fontSize: 15, fontWeight: FontWeight.w700);

class _UpgradesTab extends StatelessWidget {
  const _UpgradesTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        const OddsTable(
          column: AppStrings.levelColumn,
          rows: Balance.upgradeTierOdds,
        ),
        const SizedBox(height: 10),
        Text(
          AppStrings.guaranteed(Balance.guaranteedTierLevels.join(', ')),
          style: _muted,
        ),
        const SizedBox(height: 14),
        Text(AppStrings.evenUpgrades(StatType.values.length), style: _strong),
        const Text(AppStrings.valuesByTier, style: _muted),
        const SizedBox(height: 6),
        for (final stat in StatType.values)
          _InfoRow(
            icon: stat,
            label: AppStrings.statName(stat.name),
            value: Balance.upgradeAmounts[stat]!
                .map((amount) => formatStatChange(stat, amount))
                .join(' / '),
          ),
      ],
    );
  }
}

class _ShopTab extends StatelessWidget {
  const _ShopTab();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        const OddsTable(
          column: AppStrings.waveColumn,
          rows: Balance.shopTierOdds,
          // Xong đợt cuối là hết ván, không còn cửa hàng.
          last: Balance.waveCount - 1,
        ),
        const SizedBox(height: 14),
        Text(AppStrings.shopSplit(Balance.shopWeaponPercent), style: _strong),
        const Text(AppStrings.evenShop, style: _muted),
        const SizedBox(height: 10),
        const Text(AppStrings.weapons, style: _strong),
        for (final type in WeaponType.values)
          _InfoRow(
            icon: type,
            label: Weapon(type).name,
            value: AppStrings.gems(Weapon(type).price),
          ),
        const SizedBox(height: 10),
        const Text(AppStrings.itemKind, style: _strong),
        for (final type in ItemType.values)
          _InfoRow(
            icon: type,
            label: Item(type).name,
            value: AppStrings.gems(Item(type).price),
          ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final Enum icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          GameIcon(icon, size: 22),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: const TextStyle(fontSize: 14))),
          const SizedBox(width: 8),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(value, style: _muted),
            ),
          ),
        ],
      ),
    );
  }
}
