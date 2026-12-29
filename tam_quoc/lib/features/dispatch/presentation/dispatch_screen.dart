import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/entities/reward.dart';
import '../../../core/time/game_day.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/every_second.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_row.dart';
import '../../../core/widgets/reward_popup.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../camp/camp_di.dart';
import '../../camp/domain/entities/camp.dart';
import '../../inventory/inventory_di.dart';
import '../dispatch_di.dart';
import '../domain/entities/dispatch_rules.dart';
import '../domain/entities/dispatch_trip.dart';
import '../domain/services/dispatch_crew.dart';
import 'dispatch_labels.dart';

/// Tửu Lâu: cử tướng đi làm việc lấy quà.
class DispatchScreen extends ConsumerWidget {
  const DispatchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trips = ref.watch(tripsProvider);
    final jobs = ref.watch(openJobsProvider);
    final limit = ref.watch(groupLimitProvider);
    final free = ref.watch(freeHeroesProvider);
    final clock = ref.watch(clockProvider);
    final now = clock();
    final names = {
      for (final job in ref.watch(dispatchRulesProvider).allJobs)
        job.id: job.name,
    };
    final nextHall = ref
        .watch(dispatchRulesProvider)
        .nextGroupAt(ref.watch(campProvider).levelOf(Building.hall));
    // Ngón tay hướng dẫn chỉ vào việc đầu tiên đi được.
    final firstReady = jobs
        .where((job) => DispatchCrew.pick(job, free) != null)
        .firstOrNull;

    void claim([DispatchTrip? trip]) {
      final reward = ref.read(dispatchControllerProvider).claim(trip);
      if (reward.isEmpty) return;
      unawaited(
        showRewards(context, tiles: ref.read(rewardTilesProvider)(reward)),
      );
    }

    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(
        AppStrings.campTavern,
        trailing: [MoneyChips()],
      ),
      bottom: BackFooter(
        actions: [
          if (trips.any((trip) => trip.isDone(now)))
            GameButton(AppStrings.claimAll, width: 150, onPressed: claim),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
        child: Column(
          children: [
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 13, 24, 13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(AppStrings.groupsOut(trips.length, limit)),
                      ),
                      EverySecond(
                        (_) => Text(
                          AppStrings.newJobsIn(
                            formatCountdown(GameDay.untilNext(clock())),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (nextHall != null)
                    Text(
                      AppStrings.nextGroup(nextHall),
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 15,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    for (final trip in trips)
                      _TripRow(
                        trip,
                        names[trip.jobId] ?? AppStrings.oldJob,
                        onClaim: () => claim(trip),
                      ),
                    for (final job in jobs)
                      _JobRow(
                        job,
                        isGuided: job == firstReady,
                        isReady: DispatchCrew.pick(job, free) != null,
                        onSend: () => trips.length >= limit
                            ? showGameToast(context, AppStrings.groupsFull)
                            : unawaited(
                                Navigator.pushNamed(
                                  context,
                                  AppRoutes.dispatchCrew,
                                  arguments: job.id,
                                ),
                              ),
                      ),
                    const SizedBox(height: 10),
                    Text(
                      jobs.isEmpty
                          ? AppStrings.noJobsLeft
                          : AppStrings.dispatchHint,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends ConsumerWidget {
  const _Row({
    required this.name,
    required this.reward,
    required this.detail,
    required this.action,
    this.time,
  });

  final String name;
  final String? time;
  final Reward reward;
  final Widget detail;
  final Widget action;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PaperRow(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(name, style: AppTextStyles.display(20)),
              ),
            ),
            if (time case final time?) ...[
              const SizedBox(width: 8),
              Text(time),
            ],
          ],
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final tile in ref.watch(rewardTilesProvider)(reward))
                    ItemTile.data(tile, size: 42),
                ],
              ),
            ),
            const SizedBox(width: 8),
            action,
          ],
        ),
        const SizedBox(height: 5),
        detail,
      ],
    ),
  );
}

class _JobRow extends ConsumerWidget {
  const _JobRow(
    this.job, {
    required this.isGuided,
    required this.isReady,
    required this.onSend,
  });

  final DispatchJob job;
  final bool isGuided;
  final bool isReady;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final button = GameButton(
      AppStrings.sendCrew,
      isSmall: true,
      width: 100,
      style: isReady ? GameButtonStyle.red : GameButtonStyle.teal,
      onPressed: onSend,
    );
    return _Row(
      name: job.name,
      time: AppStrings.hours(job.time.inHours),
      reward: ref.watch(dispatchControllerProvider).rewardOf(job),
      action: isGuided ? CoachTarget('dispatch.send', child: button) : button,
      detail: Text(
        '${AppStrings.need} ${jobNeeds(job)}',
        style: AppTextStyles.body.copyWith(
          color: AppColors.textMuted,
          fontSize: 15,
        ),
      ),
    );
  }
}

class _TripRow extends ConsumerWidget {
  const _TripRow(this.trip, this.name, {required this.onClaim});

  final DispatchTrip trip;
  final String name;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heroes = ref.watch(heroesProvider);
    final clock = ref.watch(clockProvider);
    return _Row(
      name: name,
      reward: trip.reward,
      action: trip.isDone(clock())
          ? GameButton(
              AppStrings.claim,
              isSmall: true,
              width: 100,
              onPressed: onClaim,
            )
          : EverySecond(
              (_) => Text(
                AppStrings.timeLeft(formatCountdown(trip.left(clock()))),
              ),
            ),
      detail: Row(
        children: [
          for (final id in trip.heroIds)
            if (heroes[id] case final hero?)
              Padding(
                padding: const EdgeInsets.only(right: 5),
                child: HeroFace(id, hero.role, hero.faction, size: 34),
              ),
        ],
      ),
    );
  }
}
