import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../constants/app_text_styles.dart';
import '../drawing/game_icon.dart';
import 'coach_target.dart';
import 'game_tap.dart';
import 'lock_icon.dart';
import 'news_dot.dart';
import 'wave_painter.dart';

/// Năm khu chính của game, theo thứ tự trên thanh dưới.
enum GameTab {
  city(AppStrings.tabCity, GameIcon.city),
  camp(AppStrings.tabCamp, GameIcon.camp),
  bag(AppStrings.tabBag, GameIcon.bag),
  heroes(AppStrings.tabHeroes, GameIcon.helmet),
  campaign(AppStrings.tabCampaign, GameIcon.swords);

  const GameTab(this.label, this.icon);

  final String label;
  final GameIcon icon;
}

class GameTabBar extends StatelessWidget {
  const GameTabBar({
    required this.current,
    required this.onSelected,
    this.news = const {},
    this.locked = const {},
    super.key,
  });

  final GameTab current;
  final ValueChanged<GameTab> onSelected;

  /// Các khu đang có chấm đỏ.
  final Set<GameTab> news;

  /// Các khu chưa mở: vẫn bấm được để xem vì sao.
  final Set<GameTab> locked;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    return SizedBox(
      height: 92 + bottom,
      child: CustomPaint(
        painter: const WavePainter(),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottom),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final tab in GameTab.values)
                Expanded(
                  child: CoachTarget(
                    'tab.${tab.name}',
                    child: _TabItem(
                      tab: tab,
                      isSelected: tab == current,
                      hasNews: news.contains(tab),
                      isLocked: locked.contains(tab),
                      onTap: () => onSelected(tab),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabItem extends StatelessWidget {
  const _TabItem({
    required this.tab,
    required this.isSelected,
    required this.hasNews,
    required this.isLocked,
    required this.onTap,
  });

  final GameTab tab;
  final bool isSelected;
  final bool hasNews;
  final bool isLocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final disc = isSelected ? 58.0 : 46.0;
    return GameTap(
      onTap: onTap,
      selected: isSelected,
      label: hasNews ? '${tab.label}, ${AppStrings.hasNews}' : tab.label,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: disc,
                height: disc,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? null : const Color(0x590C1414),
                  gradient: isSelected
                      ? const RadialGradient(
                          colors: [
                            Color(0xFFF0B85A),
                            Color(0x8CD9722B),
                            Color(0x00D9722B),
                          ],
                          stops: [0, 0.76, 1],
                        )
                      : null,
                ),
                child: Opacity(
                  opacity: isLocked ? 0.35 : 1,
                  child: GameIconView(tab.icon, size: isSelected ? 46 : 34),
                ),
              ),
              if (isLocked)
                const Positioned(right: 0, bottom: 0, child: LockIcon(size: 20))
              else if (hasNews)
                const Positioned(right: 0, top: 0, child: NewsDot()),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 0, 2, 10),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                tab.label,
                maxLines: 1,
                style: AppTextStyles.display(
                  isSelected ? 15 : 14,
                  color: isSelected ? AppColors.textSelected : AppColors.paper,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
