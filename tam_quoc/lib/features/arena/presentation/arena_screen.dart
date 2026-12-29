import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_tabs.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/domain/entities/lineup.dart';
import '../../profile/profile_di.dart';
import '../arena_di.dart';
import '../domain/entities/arena.dart';
import 'widgets/arena_board.dart';
import 'widgets/arena_prizes.dart';
import 'widgets/arena_rival_list.dart';

/// Võ Đài: đấu với đối thủ máy để lên hạng, hết mùa nhận thưởng.
class ArenaScreen extends ConsumerStatefulWidget {
  const ArenaScreen({super.key});

  @override
  ConsumerState<ArenaScreen> createState() => _ArenaScreenState();
}

class _ArenaScreenState extends ConsumerState<ArenaScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    // Mở mùa đầu sau khung này vì đang dựng cây widget thì không được ghi.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(arenaControllerProvider).enter();
    });
  }

  @override
  Widget build(BuildContext context) {
    final season = ref.watch(arenaSeasonProvider);
    return GameScaffold(
      background: GameBackground.courtyard,
      header: const ScreenTitleBar(AppStrings.arena, trailing: [MoneyChips()]),
      bottom: BackFooter(
        actions: [
          if (_tab == 0 && season != null)
            GameButton(
              AppStrings.arenaShuffle,
              style: GameButtonStyle.teal,
              width: 170,
              onPressed: ref.read(arenaControllerProvider).shuffle,
            ),
        ],
      ),
      body: season == null
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: Column(
                children: [
                  _Standing(season),
                  const SizedBox(height: 10),
                  PaperTabs(
                    labels: AppStrings.arenaTabs,
                    current: _tab,
                    onSelected: (tab) => setState(() => _tab = tab),
                  ),
                  Expanded(
                    child: PaperPanel(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                      child: switch (_tab) {
                        0 => ArenaRivalList(season),
                        1 => ArenaBoard(season),
                        _ => ArenaPrizes(season.rank),
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _Standing extends ConsumerWidget {
  const _Standing(this.season);

  final ArenaSeason season;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerSummaryProvider);
    final rules = ref.watch(arenaRulesProvider);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF7D2A20), Color(0xFF2A1512)],
        ),
        border: Border.all(color: AppColors.ink, width: 2),
      ),
      foregroundDecoration: BoxDecoration(
        border: Border.all(color: AppColors.gold, width: 2, strokeAlign: -2),
      ),
      child: Row(
        children: [
          HeroFace(
            player.faceId,
            player.faceRole,
            player.faceFaction,
            size: 62,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: DefaultTextStyle.merge(
              style: AppTextStyles.body.copyWith(color: AppColors.textOnDark),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.arenaRank(season.rank),
                    style: AppTextStyles.display(
                      27,
                      color: AppColors.textOnDark,
                    ).copyWith(height: 1.1),
                  ),
                  Text(
                    AppStrings.arenaTurns(
                      ref.watch(arenaTurnsProvider),
                      rules.turns,
                    ),
                  ),
                  Text(
                    AppStrings.arenaDays(
                      season.daysLeft(ref.watch(todayProvider), rules),
                    ),
                  ),
                ],
              ),
            ),
          ),
          GameButton(
            AppStrings.arenaTeam,
            style: GameButtonStyle.gold,
            isSmall: true,
            width: 100,
            onPressed: () => unawaited(
              Navigator.pushNamed(
                context,
                AppRoutes.formation,
                arguments: LineupKind.arena,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
