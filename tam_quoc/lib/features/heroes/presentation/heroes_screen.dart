import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/entities/hero_traits.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/faction_filter.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/home_tab_bar.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../battle/domain/entities/lineup.dart';
import '../heroes_di.dart';

/// Danh sách tướng: đang có, hoặc còn thiếu.
class HeroesScreen extends ConsumerStatefulWidget {
  const HeroesScreen({this.isTab = false, super.key});

  /// Là một trong năm khu của màn chính, hay mở chồng lên từ nơi khác.
  final bool isTab;

  @override
  ConsumerState<HeroesScreen> createState() => _HeroesScreenState();
}

class _HeroesScreenState extends ConsumerState<HeroesScreen> {
  Faction? _faction;
  bool _showsMissing = false;

  void _open(String heroId) => unawaited(
    Navigator.pushNamed(context, AppRoutes.hero, arguments: heroId),
  );

  @override
  Widget build(BuildContext context) {
    final profiles = ref.watch(heroesProvider);
    final owned = ref.watch(rosterHeroesProvider);
    final roster = ref.watch(rosterProvider);
    final lineup = ref.watch(lineupsProvider).of(LineupKind.campaign);
    bool matches(Faction faction) => _faction == null || _faction == faction;

    final cards = <Widget>[
      if (_showsMissing)
        for (final hero
            in profiles.values
                .where((hero) => !roster.owns(hero.id) && matches(hero.faction))
                .toList()
              ..sort((a, b) => a.rarity.index.compareTo(b.rarity.index)))
          GameTap(
            onTap: () => _open(hero.id),
            label: '${hero.name}, ${AppStrings.notOwned}',
            child: HeroCard(
              heroId: hero.id,
              name: hero.name,
              faction: hero.faction,
              role: hero.role,
              rarity: hero.rarity,
              isDimmed: true,
            ),
          )
      else
        for (final hero in owned)
          if (matches(hero.profile.faction))
            GameTap(
              onTap: () => _open(hero.id),
              label:
                  '${hero.profile.name}, ${AppStrings.level(hero.owned.level)}',
              child: HeroCard(
                heroId: hero.id,
                name: hero.profile.name,
                faction: hero.profile.faction,
                role: hero.profile.role,
                rarity: hero.profile.rarity,
                level: hero.owned.level,
                stars: hero.owned.stars,
                isInTeam: lineup.contains(hero.id),
              ),
            ),
    ];

    return GameScaffold(
      background: GameBackground.mountain,
      header: const ScreenTitleBar(AppStrings.heroes, trailing: [MoneyChips()]),
      bottom: widget.isTab ? const HomeTabBar() : const BackFooter(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.ownedCount(owned.length, profiles.length),
                    style: AppTextStyles.display(
                      20,
                      color: AppColors.textOnDark,
                    ).copyWith(shadows: AppTextStyles.inkOutline),
                  ),
                  GameButton(
                    _showsMissing
                        ? AppStrings.ownedCount(owned.length, profiles.length)
                        : AppStrings.missingCount(
                            profiles.length - owned.length,
                          ),
                    style: GameButtonStyle.teal,
                    isSmall: true,
                    width: 130,
                    onPressed: () =>
                        setState(() => _showsMissing = !_showsMissing),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: PaperPanel(
                padding: const EdgeInsets.all(11),
                child: cards.isEmpty
                    ? const Center(child: Text(AppStrings.noHeroes))
                    : GridView.count(
                        padding: EdgeInsets.zero,
                        crossAxisCount: 4,
                        crossAxisSpacing: 7,
                        mainAxisSpacing: 7,
                        childAspectRatio: 0.61,
                        children: cards,
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  FactionFilter(
                    selected: _faction,
                    onSelected: (faction) => setState(() => _faction = faction),
                  ),
                  GameButton(
                    AppStrings.formation,
                    width: 122,
                    isSmall: true,
                    onPressed: () => unawaited(
                      Navigator.pushNamed(context, AppRoutes.formation),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
