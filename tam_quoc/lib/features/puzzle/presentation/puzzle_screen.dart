import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_popup.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/opener_row.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../battle/domain/entities/hero_profile.dart';
import '../domain/entities/puzzle.dart';
import '../domain/entities/puzzle_plan.dart';
import '../domain/services/puzzle_solver.dart';
import '../puzzle_di.dart';
import 'puzzle_labels.dart';
import 'widgets/puzzle_board.dart';

/// Một thế: xếp chỗ, chọn người mở màn, rồi đánh.
class PuzzleScreen extends ConsumerStatefulWidget {
  const PuzzleScreen(this.index, {super.key});

  final int index;

  @override
  ConsumerState<PuzzleScreen> createState() => _PuzzleScreenState();
}

class _PuzzleScreenState extends ConsumerState<PuzzleScreen> {
  late final Puzzle _puzzle = ref
      .read(puzzleRulesProvider)
      .puzzles[widget.index];
  late PuzzlePlan _plan = PuzzleSolver.openingPlan(_puzzle);
  String? _picked;

  void _tapSlot(int slot) {
    final standing = _plan.slots[slot];
    final picked = _picked;
    if (picked == null || picked == standing) {
      return setState(() => _picked = picked == null ? standing : null);
    }
    final from = _plan.slotOf(picked)!;
    setState(() {
      _plan = PuzzlePlan({
        for (final MapEntry(:key, :value) in _plan.slots.entries)
          if (key != from && key != slot) key: value,
        slot: picked,
        from: ?standing,
      }, _plan.openerId);
      _picked = null;
    });
  }

  void _tapHero(String id) =>
      setState(() => _picked = _picked == id ? null : id);

  void _showHint() {
    final left = ref
        .read(puzzleLogProvider)
        .lossesToHint(ref.read(puzzleRulesProvider), widget.index);
    if (left > 0) {
      return showGameToast(context, AppStrings.puzzleHintLocked(left));
    }
    unawaited(
      showGamePopup<void>(
        context,
        title: AppStrings.puzzleHint,
        builder: (_) => Text(
          puzzleHintText(_puzzle.hint, ref.read(heroesProvider)),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  void _showEnemy(String id) {
    final enemy = ref.read(heroesProvider)[id]!;
    unawaited(
      showGamePopup<void>(
        context,
        title: enemy.name,
        builder: (_) => _HeroInfo(enemy, level: _puzzle.enemyLevel),
      ),
    );
  }

  void _fight() => unawaited(
    Navigator.pushNamed(
      context,
      AppRoutes.battle,
      arguments: ref
          .read(puzzleControllerProvider)
          .mission(widget.index, _plan),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final heroes = ref.watch(heroesProvider);
    final isHintOpen =
        ref
            .watch(puzzleLogProvider)
            .lossesToHint(ref.watch(puzzleRulesProvider), widget.index) ==
        0;
    final light = AppTextStyles.body.copyWith(
      color: AppColors.textOnDark,
      shadows: AppTextStyles.inkOutline,
    );
    return GameScaffold(
      background: GameBackground.battlefield,
      shade: const BoxDecoration(color: Color(0x4D101818)),
      header: ScreenTitleBar(
        AppStrings.puzzleTitle(widget.index + 1, _puzzle.name),
      ),
      bottom: BackFooter(
        actions: [
          GameButton(
            AppStrings.puzzleHint,
            style: isHintOpen ? GameButtonStyle.gold : GameButtonStyle.teal,
            width: 104,
            onPressed: _showHint,
          ),
          CoachTarget(
            'puzzle.go',
            child: GameButton(
              AppStrings.enterFight,
              width: 132,
              onPressed: _fight,
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
        child: Column(
          children: [
            Text(
              AppStrings.puzzleGoal(_puzzle.roundGoal),
              textAlign: TextAlign.center,
              style: light,
            ),
            const SizedBox(height: 6),
            Expanded(
              child: CoachTarget(
                'puzzle.board',
                child: PuzzleBoard(
                  puzzle: _puzzle,
                  heroes: heroes,
                  slots: _plan.slots,
                  picked: _picked,
                  openerId: _plan.openerId,
                  onSlot: _tapSlot,
                  onEnemy: _showEnemy,
                ),
              ),
            ),
            Row(
              children: [
                for (final side in [
                  AppStrings.puzzleOwnSide(_puzzle.level),
                  AppStrings.puzzleEnemySide(_puzzle.enemyLevel),
                ])
                  Expanded(
                    child: Text(
                      side,
                      textAlign: TextAlign.center,
                      style: light,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (final id in _puzzle.heroIds)
                        Expanded(
                          child: _HeroTile(
                            heroes[id]!,
                            isPicked: id == _picked,
                            onTap: () => _tapHero(id),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 66,
                    child: Text(
                      switch (heroes[_picked]) {
                        null => AppStrings.puzzleHow,
                        final hero =>
                          '${hero.name}: ${hero.ultimate.text} '
                              '${AppStrings.puzzlePickSlot}',
                      },
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.body.copyWith(
                        fontSize: 16,
                        height: 1.25,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            OpenerRow(
              opener: heroes[_plan.openerId]?.badge,
              team: [for (final id in _puzzle.heroIds) heroes[id]!.badge],
              onChosen: (id) =>
                  setState(() => _plan = PuzzlePlan(_plan.slots, id)),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroTile extends StatelessWidget {
  const _HeroTile(this.hero, {required this.isPicked, required this.onTap});

  final HeroProfile hero;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    selected: isPicked,
    label: '${hero.name}, ${AppStrings.role(hero.role)}',
    child: Column(
      children: [
        HeroFace(
          hero.id,
          hero.role,
          hero.faction,
          size: 50,
          isSelected: isPicked,
        ),
        const SizedBox(height: 3),
        FittedBox(
          child: Text(
            '${hero.name}\n${AppStrings.faction(hero.faction)}, '
            '${AppStrings.role(hero.role)}',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(fontSize: 14, height: 1.15),
          ),
        ),
      ],
    ),
  );
}

class _HeroInfo extends StatelessWidget {
  const _HeroInfo(this.hero, {required this.level});

  final HeroProfile hero;
  final int level;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '${AppStrings.faction(hero.faction)}, ${AppStrings.role(hero.role)}, '
        '${AppStrings.level(level)}',
        style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
      ),
      const SizedBox(height: 8),
      Text('${AppStrings.basicAttack}: ${hero.basicText}'),
      const SizedBox(height: 8),
      Text('${hero.ultimate.name}: ${hero.ultimate.text}'),
    ],
  );
}
