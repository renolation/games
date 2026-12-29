import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/entities/game_feature.dart';
import '../../../core/entities/hero_traits.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/faction_filter.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/health_bar.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_tabs.dart';
import '../../../core/widgets/power_tag.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../../core/widgets/star_row.dart';
import '../../../core/widgets/trait_tag.dart';
import '../../campaign/campaign_di.dart';
import '../../campaign/domain/entities/stage.dart';
import '../../heroes/domain/entities/roster_hero.dart';
import '../../heroes/heroes_di.dart';
import '../battle_di.dart';
import '../domain/entities/lineup.dart';
import '../domain/services/battle_engine.dart';
import '../domain/services/faction_bonus.dart';
import '../domain/services/team_picker.dart';
import 'widgets/formation_board.dart';
import 'widgets/formation_picker.dart';

/// Xếp trận, dàn hàng ngang: hàng trước ở bên phải, gần địch nhất. Mọi thay đổi
/// được lưu ngay nên thoát ra lúc nào cũng không mất.
class FormationScreen extends ConsumerStatefulWidget {
  const FormationScreen({this.kind = LineupKind.campaign, super.key});

  /// Đội mở ra trước.
  final LineupKind kind;

  @override
  ConsumerState<FormationScreen> createState() => _FormationScreenState();
}

class _FormationScreenState extends ConsumerState<FormationScreen> {
  late LineupKind _kind = widget.kind;
  Faction? _faction;

  /// Tướng đang chờ chọn ô.
  String? _picked;

  Map<String, double> get _health => ref.read(troopHealthProvider(_kind));

  /// Người đang nghỉ thì trả lại ô cho người khác.
  Lineup get _lineup {
    var lineup = ref.read(lineupsProvider).of(_kind);
    for (final MapEntry(:key, :value) in _health.entries) {
      if (value == 0) lineup = lineup.remove(key);
    }
    return lineup;
  }

  void _save(Lineup lineup) {
    ref.read(lineupControllerProvider).save(_kind, lineup);
    setState(() => _picked = null);
  }

  void _tapSlot(int slot) {
    final lineup = _lineup;
    final picked = _picked;
    final standing = lineup.slots[slot];
    if (picked == null) {
      if (standing != null) setState(() => _picked = standing);
    } else if (picked == standing) {
      setState(() => _picked = null);
    } else {
      _save(lineup.place(picked, slot));
    }
  }

  void _tapHero(RosterHero hero) {
    if (_health[hero.id] == 0) {
      return showGameToast(context, AppStrings.passFallen(hero.profile.name));
    }
    final lineup = _lineup;
    if (lineup.contains(hero.id)) return _save(lineup.remove(hero.id));
    if (lineup.freeSlotFor(hero.profile.role) case final slot?) {
      return _save(lineup.place(hero.id, slot));
    }
    setState(() => _picked = _picked == hero.id ? null : hero.id);
    if (_picked != null) showGameToast(context, AppStrings.teamFull);
  }

  void _quickFill() {
    final heroes = {
      for (final hero in ref.read(troopsProvider(_kind)))
        if (_health[hero.id] != 0) hero.id: hero,
    };
    final picker = TeamPicker(
      shape: _lineup.shape,
      memberAt: (hero, slot) => heroes[hero.id]!.memberAt(slot),
      rivals: ref.read(upcomingRivalsProvider),
    );
    _save(picker.pick([for (final hero in heroes.values) hero.profile]));
  }

  Future<void> _chooseShape() async {
    final shape = await showFormationPicker(context, _lineup.shape);
    if (shape != null && mounted) _save(_lineup.withShape(shape));
  }

  void _selectTab(int index) {
    final needed = switch (LineupKind.values[index]) {
      LineupKind.campaign || LineupKind.pass => null,
      LineupKind.arena => (GameFeature.arena, AppStrings.arena),
      LineupKind.trial => (GameFeature.dailyBoss, AppStrings.trials),
    };
    if (needed case (final feature, final name)
        when !ref.read(featureOpenProvider(feature))) {
      return showGameToast(
        context,
        AppStrings.lockedFeature(name, Stage.labelOf(feature.unlockStage)),
      );
    }
    setState(() {
      _kind = LineupKind.values[index];
      _picked = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(lineupsProvider);
    final health = ref.watch(troopHealthProvider(_kind));
    final lineup = _lineup;
    final squad = ref.watch(squadProvider(_kind));
    final heroes = ref.watch(troopsProvider(_kind));
    final shown = [
      for (final hero in heroes)
        if (_faction == null || hero.profile.faction == _faction) hero,
    ];
    return GameScaffold(
      background: GameBackground.courtyard,
      header: const ScreenTitleBar(AppStrings.formation),
      bottom: BackFooter(
        actions: [
          CoachTarget(
            'formation.save',
            child: GameButton(
              AppStrings.save,
              style: GameButtonStyle.teal,
              width: 130,
              onPressed: () {
                showGameToast(context, AppStrings.saved);
                Navigator.pop(context);
              },
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                PowerTag(squad.power),
                Flexible(
                  child: Text(
                    _statusOf(squad),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textOnDark,
                      shadows: AppTextStyles.inkOutline,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: FormationBoard(
              lineup: lineup,
              squad: squad,
              picked: _picked,
              onSlot: _tapSlot,
            ),
          ),
          // Đội Vượt Quan có máu và tướng mượn riêng nên không chung thẻ.
          if (_kind != LineupKind.pass)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: PaperTabs(
                labels: AppStrings.formationTabs,
                current: _kind.index,
                onSelected: _selectTab,
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: SizedBox(
              height: 204,
              child: PaperPanel(
                padding: const EdgeInsets.all(10),
                child: shown.isEmpty
                    ? const Center(child: Text(AppStrings.noHeroes))
                    : GridView.builder(
                        padding: EdgeInsets.zero,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 5,
                              crossAxisSpacing: 6,
                              mainAxisSpacing: 7,
                              mainAxisExtent: 82,
                            ),
                        itemCount: shown.length,
                        itemBuilder: (_, index) => CoachTarget(
                          'formation.hero.${shown[index].id}',
                          child: _RosterTile(
                            hero: shown[index],
                            health: _kind == LineupKind.pass
                                ? health[shown[index].id] ?? 1
                                : null,
                            isGuest: !ref
                                .watch(rosterProvider)
                                .owns(shown[index].id),
                            isInTeam: lineup.contains(shown[index].id),
                            isPicked: _picked == shown[index].id,
                            onTap: () => _tapHero(shown[index]),
                          ),
                        ),
                      ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 6, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _DiamondButton(
                  '${AppStrings.formationShape}\n'
                  '${AppStrings.shape(lineup.shape)}',
                  onTap: () => unawaited(_chooseShape()),
                ),
                FactionFilter(
                  selected: _faction,
                  onSelected: (faction) => setState(() => _faction = faction),
                ),
                CoachTarget(
                  'formation.quick',
                  child: _DiamondButton(
                    AppStrings.quickFill,
                    onTap: _quickFill,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _statusOf(Squad squad) {
    final picked = ref.read(heroesProvider)[_picked];
    if (picked != null) return AppStrings.pickSlotFor(picked.name);
    final factions = [
      for (final hero in squad.heroes.values) hero.profile.faction,
    ];
    return switch (largestFaction(factions)) {
      null => AppStrings.noHeroInTeam,
      (final faction, final count) => AppStrings.sameFaction(
        count,
        AppStrings.faction(faction),
        BattleEngine.factionBonus(factions),
      ),
    };
  }
}

class _RosterTile extends StatelessWidget {
  const _RosterTile({
    required this.hero,
    required this.isInTeam,
    required this.isPicked,
    required this.onTap,
    required this.health,
    required this.isGuest,
  });

  final RosterHero hero;

  /// Máu còn lại trong chuyến Vượt Quan; null thì không hiện.
  final double? health;
  final bool isGuest;
  final bool isInTeam;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final profile = hero.profile;
    return GameTap(
      onTap: onTap,
      selected: isInTeam,
      label: '${profile.name}, ${AppStrings.level(hero.owned.level)}',
      child: Container(
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: AppColors.ink, width: 2),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.faction(profile.faction),
              const Color(0xFF1B2423),
            ],
          ),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          color: isInTeam || health == 0 ? const Color(0x8C0C1010) : null,
          border: Border.all(
            color: isPicked ? const Color(0xFFFFFFFF) : AppColors.gold,
            width: isPicked ? 3 : 2,
            strokeAlign: -2,
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              left: 6,
              right: 6,
              top: 12,
              child: HeroFace(profile.id, profile.role, profile.faction),
            ),
            Positioned(
              left: 0,
              top: 0,
              child: TraitTag.faction(profile.faction),
            ),
            Positioned(right: 2, top: 2, child: LevelBadge(hero.owned.level)),
            Positioned(
              left: 0,
              right: 0,
              bottom: 2,
              child: ColoredBox(
                color: const Color(0xB3141210),
                child: Column(
                  children: [
                    StarRow(hero.owned.stars, size: 9),
                    FittedBox(
                      child: Text(
                        profile.name,
                        maxLines: 1,
                        style: AppTextStyles.body.copyWith(
                          color: const Color(0xFFFFFFFF),
                          fontSize: 12,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (health case final health? when health > 0)
              Positioned(
                left: 3,
                right: 3,
                bottom: 29,
                child: HealthBar(health, height: 5),
              ),
            if (health == 0 || isGuest)
              Center(
                child: Text(
                  health == 0 ? AppStrings.passResting : AppStrings.passGuest,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textOnDark,
                    shadows: AppTextStyles.inkOutline,
                  ),
                ),
              ),
            if (isInTeam)
              const Center(
                child: Icon(
                  Icons.check_rounded,
                  size: 44,
                  color: Color(0xFFE8F1F0),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DiamondButton extends StatelessWidget {
  const _DiamondButton(this.label, {required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    child: SizedBox(
      width: 68,
      height: 58,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: 0.785398,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.teal,
                border: Border.all(color: AppColors.gold, width: 2),
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: AppTextStyles.display(
                15,
                color: AppColors.textOnDark,
              ).copyWith(shadows: AppTextStyles.inkOutline, height: 1.1),
            ),
          ),
        ],
      ),
    ),
  );
}
