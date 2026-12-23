import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/drawing/character_drawings.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/character_view.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../../gameplay/domain/balance.dart';
import '../../domain/entities/permanent_upgrade.dart';
import '../../domain/entities/skin.dart';
import '../providers/progress_notifier.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({this.bottomBar, super.key});

  /// Do app truyền vào, để màn này không phụ thuộc feature quảng cáo.
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final level = progress.playerLevel.level;
    return Scaffold(
      bottomNavigationBar: bottomBar == null
          ? null
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [bottomBar!],
            ),
      body: MenuLayout(
        children: [
          const Spacer(),
          const ScreenTitle(AppStrings.homeTitle, fontSize: 38),
          const SizedBox(height: 8),
          Text(
            AppStrings.homeSummary(
              level,
              formatThousands(progress.bestScore),
              formatThousands(progress.coins),
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 15),
          ),
          const SizedBox(height: 32),
          _Mascots(skin: progress.skin),
          const SizedBox(height: 32),
          MenuButton(
            label: AppStrings.play,
            isPrimary: true,
            height: 72,
            onPressed: () => Navigator.pushNamed(context, AppRoutes.game),
          ),
          const SizedBox(height: 32),
          const Text(
            AppStrings.permanentUpgrades,
            style: TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Expanded(
                child: _UpgradeCard(
                  AppStrings.permanentHp,
                  PermanentUpgradeType.hp,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: _UpgradeCard(
                  AppStrings.permanentDamage,
                  PermanentUpgradeType.damage,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          const Spacer(flex: 3),
          MenuButton(
            label: AppStrings.skinsButton(
              Skin.unlockedCount(level),
              Skin.values.length,
            ),
            onPressed: () => Navigator.pushNamed(context, AppRoutes.skins),
          ),
          const SizedBox(height: 16),
          MenuButton(
            label: AppStrings.settings,
            onPressed: () => Navigator.pushNamed(context, AppRoutes.settings),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}

class _Mascots extends StatelessWidget {
  const _Mascots({required this.skin});

  final Skin skin;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 128,
      child: Stack(
        children: [
          const Align(
            alignment: Alignment(-0.8, 0.8),
            child: CharacterView(draw: drawSlime, size: 32),
          ),
          Center(child: Image.asset(skin.characterAsset)),
          const Align(
            alignment: Alignment(0.85, -0.7),
            child: CharacterView(draw: drawBat, size: 44),
          ),
        ],
      ),
    );
  }
}

class _UpgradeCard extends ConsumerWidget {
  const _UpgradeCard(this.title, this.type);

  final String title;
  final PermanentUpgradeType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
    final level = progress.levelOf(type);
    return MenuButton(
      label: title,
      subtitle: AppStrings.permanentLevel(
        level,
        Balance.permanentMaxLevel,
        permanentUpgradeCost(level),
      ),
      height: 88,
      onPressed: progress.canBuy(type)
          ? () => ref.read(progressProvider.notifier).buy(type)
          : null,
    );
  }
}
