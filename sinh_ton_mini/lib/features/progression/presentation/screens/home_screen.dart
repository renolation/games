import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../../dailies/presentation/providers/dailies_notifier.dart';
import '../../../gameplay/domain/balance.dart';
import '../../../gameplay/domain/entities/enemy_type.dart';
import '../../domain/entities/skin.dart';
import '../providers/progress_notifier.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({this.bottomBar, super.key});

  /// Do app truyền vào, để màn này không phụ thuộc feature quảng cáo.
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressProvider);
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
              progress.playerLevel.level,
              formatThousands(progress.bestScore),
              formatThousands(progress.coins),
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 15),
          ),
          const SizedBox(height: 32),
          _Mascots(skin: progress.skin),
          const SizedBox(height: 28),
          MenuButton(
            label: AppStrings.play,
            isPrimary: true,
            height: 72,
            onPressed: () => Navigator.pushNamed(context, AppRoutes.maps),
          ),
          const SizedBox(height: 16),
          _DailyCard(
            pending: ref.watch(
              dailiesProvider.select((daily) => daily.pendingRewards),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _NavCard(
                  title: AppStrings.homeUpgradesCard,
                  subtitle: AppStrings.homeUpgradesCardSub,
                  onTap: () => Navigator.pushNamed(context, AppRoutes.upgrades),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _NavCard(
                  title: AppStrings.homeStarsCard(
                    progress.totalStars,
                    Balance.mapCount * Balance.mapStarCount,
                  ),
                  subtitle: AppStrings.homeStarsCardSub,
                  onTap: () => Navigator.pushNamed(context, AppRoutes.maps),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Spacer(flex: 3),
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
          Align(
            alignment: const Alignment(-0.85, 0.8),
            child: Image.asset(EnemyType.slime.idleAsset, width: 52),
          ),
          Center(child: Image.asset(skin.characterAsset)),
          Align(
            alignment: const Alignment(0.9, -0.7),
            child: Image.asset(EnemyType.bat.idleAsset, width: 60),
          ),
        ],
      ),
    );
  }
}

/// Thẻ "Nhiệm vụ hôm nay" trên Trang chủ, kèm chấm đỏ khi có thưởng chờ nhận.
class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.pending});

  final int pending;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      onTap: () => Navigator.pushNamed(context, AppRoutes.dailyQuests),
      child: Row(
        children: [
          const Icon(Icons.task_alt_rounded, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  AppStrings.homeDailyCard,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  AppStrings.homeDailyCardSub(pending),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          if (pending > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: const BoxDecoration(
                color: AppColors.danger,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$pending',
                style: const TextStyle(
                  color: AppColors.text,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Nửa thẻ điều hướng (Nâng cấp, Sao bản đồ) trên Trang chủ.
class _NavCard extends StatelessWidget {
  const _NavCard({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _CardShell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _CardShell extends StatelessWidget {
  const _CardShell({required this.child, required this.onTap});

  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: AppColors.border, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    );
  }
}
