import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../battle/domain/entities/hero_profile.dart';
import '../../heroes/heroes_di.dart';
import '../../inventory/inventory_di.dart';
import '../dispatch_di.dart';
import '../domain/entities/dispatch_rules.dart';
import '../domain/services/dispatch_crew.dart';
import 'dispatch_labels.dart';

/// Chọn tướng cho một việc.
class DispatchCrewScreen extends ConsumerStatefulWidget {
  const DispatchCrewScreen(this.jobId, {super.key});

  final String jobId;

  @override
  ConsumerState<DispatchCrewScreen> createState() => _DispatchCrewScreenState();
}

class _DispatchCrewScreenState extends ConsumerState<DispatchCrewScreen> {
  final _chosen = <String>[];

  /// Giữ lại từ lúc mở: qua 0 giờ thì danh sách việc đổi, màn này vẫn vẽ được.
  late final DispatchJob? _job = ref
      .read(openJobsProvider)
      .where((job) => job.id == widget.jobId)
      .firstOrNull;

  void _toggle(HeroProfile hero, DispatchJob job) => setState(() {
    if (_chosen.remove(hero.id)) return;
    if (_chosen.length < job.heroCount) {
      _chosen.add(hero.id);
    } else {
      showGameToast(context, AppStrings.crewFull);
    }
  });

  void _quick(DispatchJob job) {
    final crew = DispatchCrew.pick(job, ref.read(freeHeroesProvider));
    if (crew == null) return showGameToast(context, AppStrings.crewMissing);
    setState(() {
      _chosen
        ..clear()
        ..addAll(crew.map((hero) => hero.id));
    });
  }

  void _send(DispatchJob job) {
    final isSent = ref.read(dispatchControllerProvider).send(job, _chosen);
    showGameToast(
      context,
      isSent ? AppStrings.crewSent(job.time.inHours) : AppStrings.jobGone,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final job = _job;
    if (job == null) {
      return const GameScaffold(
        background: GameBackground.room,
        header: ScreenTitleBar(AppStrings.campTavern),
        bottom: BackFooter(),
        body: Center(child: PaperPanel(child: Text(AppStrings.jobGone))),
      );
    }
    final heroes = ref.watch(heroesProvider);
    final free = {for (final hero in ref.watch(freeHeroesProvider)) hero.id};
    final all = ref.watch(rosterHeroesProvider);
    final crew = [for (final id in _chosen) heroes[id]!];
    final isUnited = DispatchCrew.isUnited(crew);
    final reward = ref
        .watch(dispatchControllerProvider)
        .rewardOf(job, isUnited: isUnited);
    final percent = ref.watch(dispatchRulesProvider).sameFactionPercent;
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(AppStrings.pickCrew),
      bottom: BackFooter(
        actions: [
          CoachTarget(
            'dispatch.quick',
            child: GameButton(
              AppStrings.quickPick,
              style: GameButtonStyle.teal,
              width: 132,
              onPressed: () => _quick(job),
            ),
          ),
          CoachTarget(
            'dispatch.go',
            child: GameButton(
              AppStrings.sendCrew,
              width: 120,
              onPressed: DispatchCrew.fits(job, crew) ? () => _send(job) : null,
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
        child: Column(
          children: [
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 14, 24, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(job.name, style: AppTextStyles.display(22)),
                  Text(
                    '${AppStrings.hours(job.time.inHours)} · ${jobNeeds(job)}',
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (final tile in ref.watch(rewardTilesProvider)(reward))
                        Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: ItemTile.data(tile, size: 44),
                        ),
                    ],
                  ),
                  if (job.heroCount > 1) ...[
                    const SizedBox(height: 6),
                    Text(
                      isUnited
                          ? AppStrings.unitedOn(percent)
                          : AppStrings.unitedHint(percent),
                      style: AppTextStyles.body.copyWith(
                        color: isUnited ? AppColors.good : AppColors.textMuted,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: PaperPanel(
                padding: const EdgeInsets.all(11),
                child: GridView.count(
                  padding: EdgeInsets.zero,
                  crossAxisCount: 4,
                  crossAxisSpacing: 7,
                  mainAxisSpacing: 7,
                  childAspectRatio: 0.61,
                  children: [
                    for (final hero in [
                      ...all.where((it) => free.contains(it.id)),
                      ...all.where((it) => !free.contains(it.id)),
                    ])
                      _CrewCard(
                        hero.profile,
                        isBusy: !free.contains(hero.id),
                        isChosen: _chosen.contains(hero.id),
                        onTap: () => free.contains(hero.id)
                            ? _toggle(hero.profile, job)
                            : showGameToast(context, AppStrings.heroBusy),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              AppStrings.chosenCount(_chosen.length, job.heroCount),
              style: AppTextStyles.body.copyWith(
                color: AppColors.textOnDark,
                shadows: AppTextStyles.inkOutline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CrewCard extends StatelessWidget {
  const _CrewCard(
    this.hero, {
    required this.isBusy,
    required this.isChosen,
    required this.onTap,
  });

  final HeroProfile hero;
  final bool isBusy;
  final bool isChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    selected: isChosen,
    label: [
      hero.name,
      AppStrings.role(hero.role),
      if (isBusy) AppStrings.away,
    ].join(', '),
    child: Stack(
      fit: StackFit.expand,
      children: [
        HeroCard(
          heroId: hero.id,
          name: hero.name,
          faction: hero.faction,
          role: hero.role,
          rarity: hero.rarity,
          isDimmed: isBusy,
        ),
        Positioned(
          right: 4,
          top: 5,
          child: _Tag(AppStrings.role(hero.role), AppColors.chip),
        ),
        if (isBusy || isChosen)
          Positioned(
            left: 0,
            right: 0,
            bottom: 30,
            child: Center(
              child: _Tag(
                isBusy ? AppStrings.away : AppStrings.chosen,
                isBusy ? AppColors.ink : AppColors.red,
              ),
            ),
          ),
        if (isChosen)
          IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                border: Border.all(color: AppColors.textSelected, width: 4),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    color: color,
    child: Text(
      text,
      textScaler: TextScaler.noScaling,
      style: AppTextStyles.body.copyWith(
        color: AppColors.textOnDark,
        fontSize: 14,
        height: 1.2,
      ),
    ),
  );
}
