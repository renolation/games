import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_routes.dart';
import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/game_resource.dart';
import '../../core/entities/reward.dart';
import '../battle/battle_di.dart';
import '../battle/domain/entities/lineup.dart';
import '../camp/camp_di.dart';
import '../campaign/campaign_di.dart';
import '../campaign/domain/entities/stage.dart';
import '../heroes/domain/entities/roster_hero.dart';
import '../heroes/domain/services/hero_training.dart';
import '../heroes/heroes_di.dart';
import '../inventory/inventory_di.dart';
import '../profile/profile_di.dart';
import 'data/tutorial_codecs.dart' as codecs;
import 'domain/entities/tutorial_script.dart';

const tutorialSlice = codecs.tutorialSlice;

final tutorialScriptProvider = Provider<List<TutorialSection>>(
  (ref) => throw StateError('tutorialScriptProvider must be overridden'),
);

final tutorialFactsProvider = Provider<TutorialFacts>(SaveTutorialFacts.new);

/// Đọc thẳng tiến trình hiện tại, không giữ bản sao.
class SaveTutorialFacts implements TutorialFacts {
  SaveTutorialFacts(this._ref);

  final Ref _ref;

  Lineup get _team => _ref.read(lineupsProvider).of(LineupKind.campaign);

  @override
  bool get isNamed => _ref.read(profileProvider).name.isNotEmpty;
  @override
  int get cleared => _ref.read(campaignProvider).normalCleared;
  @override
  int get teamSize => _team.slots.length;
  @override
  int get wornGear => _ref.read(rosterProvider).wornGear.length;
  @override
  int get breakthroughs => _ref
      .read(rosterProvider)
      .heroes
      .values
      .fold(0, (sum, hero) => sum + hero.breakthrough);
  @override
  bool get hasLost => hasDone(Activity.defeat.name);
  @override
  bool owns(String heroId) => _ref.read(rosterProvider).owns(heroId);
  @override
  bool isInTeam(String heroId) => _team.contains(heroId);
  @override
  int levelOf(String heroId) => _ref.read(rosterProvider)[heroId]?.level ?? 0;
  @override
  bool isFinished(String sectionId) => _ref
      .read(gameSaveProvider)
      .read(tutorialSlice)
      .finished
      .contains(sectionId);
  @override
  bool hasDone(String activity) =>
      (_ref.read(activityProvider).total[Activity.values.byName(activity)] ??
          0) >
      0;
  @override
  bool get canBreakThrough => cappedHero != null;
  @override
  bool get canStarUp => starHero != null;
  @override
  int get clearedHard => _ref.read(campaignProvider).clearedIn(Difficulty.hard);
  @override
  bool get canForge {
    final wallet = _ref.read(walletProvider);
    final blueprints = _ref.read(bagProvider).countOf(ItemKind.blueprint);
    return _ref
        .read(heroEconomyProvider)
        .gearTypes
        .values
        .any(
          (type) =>
              _ref.read(campControllerProvider).canForge(type) &&
              wallet.covers(CampController.costOf(type)) &&
              blueprints >= type.blueprints,
        );
  }

  /// Tướng tăng sao được ngay, ưu tiên người trong đội.
  RosterHero? get starHero {
    final ready = _ref
        .read(rosterHeroesProvider)
        .where((hero) => _ref.read(heroTodoProvider(hero.id)).star);
    return ready.where((hero) => _team.contains(hero.id)).firstOrNull ??
        ready.firstOrNull;
  }

  /// Tướng mạnh nhất trong đội đang chạm trần và đủ vàng để đột phá.
  RosterHero? get cappedHero {
    final gold = _ref.read(walletProvider)[GameResource.gold];
    final training = _ref.read(heroTrainingProvider);
    return _ref.read(rosterHeroesProvider).where((hero) {
      if (!_team.contains(hero.id) || !hero.owned.isAtCap) return false;
      final next = training.nextBreakthrough(hero.owned);
      return next != null && gold >= next.cost[GameResource.gold];
    }).firstOrNull;
  }

  /// Tướng mạnh nhất trong đội; ưu tiên người còn lên cấp được.
  RosterHero? get strongestHero {
    final team = _ref
        .read(rosterHeroesProvider)
        .where((hero) => _team.contains(hero.id));
    return team.where((hero) => !hero.owned.isAtCap).firstOrNull ??
        team.firstOrNull;
  }

  /// Cấp cao nhất của địch ở ải đang chờ.
  int get nextEnemyLevel =>
      _ref
          .read(nextStageProvider)
          ?.enemies
          .fold<int>(0, (top, enemy) => max(top, enemy.level)) ??
      0;

  /// Tướng đầu tiên trong đội còn dưới [level] và đủ đồ để lên cấp.
  RosterHero? nextToTrain(int level) {
    final wallet = _ref.read(walletProvider);
    final training = _ref.read(heroTrainingProvider);
    return _ref
        .read(squadProvider(LineupKind.campaign))
        .heroes
        .values
        .where(
          (hero) =>
              hero.owned.level < level &&
              training.levelBlock(hero.owned, wallet) == TrainingBlock.none,
        )
        .firstOrNull;
  }
}

/// Mục đang chạy và bước đang chỉ.
class TutorialRun {
  const TutorialRun(this.section, this.index, this.step);

  final TutorialSection section;
  final int index;
  final TutorialStep step;
}

/// Quà vừa phát khi xong một mục, để lớp phủ mở cửa sổ báo.
typedef TutorialGift = ({TutorialSection section, Reward reward});

final tutorialProvider = NotifierProvider<TutorialController, TutorialRun?>(
  TutorialController.new,
);

class TutorialController extends Notifier<TutorialRun?> {
  @override
  TutorialRun? build() => null;

  SaveTutorialFacts get _facts =>
      ref.read(tutorialFactsProvider) as SaveTutorialFacts;

  /// Mục kế tiếp đủ điều kiện; null khi chưa có gì để chỉ.
  TutorialSection? nextSection() => ref
      .read(tutorialScriptProvider)
      .where(
        (section) =>
            !_facts.isFinished(section.id) && section.when.isMet(_facts),
      )
      .firstOrNull;

  /// Đánh dấu xong mục người chơi đã tự làm hết; null khi vẫn cần chỉ.
  TutorialGift? finishIfDone(TutorialSection section) =>
      section.isDone(_facts) ? _finish(section, isSkipped: false) : null;

  /// Quà đầu mục chỉ phát một lần, dù mục bị làm lại từ đầu. Không còn bước nào
  /// để chỉ thì mục xong luôn, không thì nó chặn mọi mục đợi phía sau.
  TutorialGift? start(TutorialSection section) {
    final progress = ref.read(gameSaveProvider).read(tutorialSlice);
    if (!progress.started.contains(section.id)) {
      ref.read(gameSaveProvider.notifier).commit((draft) {
        draft.write(
          tutorialSlice,
          progress.copyWith(started: {...progress.started, section.id}),
        );
        ref.read(rewardGranterProvider).grant(draft, section.startGift);
      });
    }
    state = _runFrom(section, 0);
    return state == null ? _finish(section, isSkipped: false) : null;
  }

  /// Có gì để chỉ không, như đột phá thì phải có tướng chạm trần.
  bool canReplay(List<TutorialStep> steps) =>
      _runFrom(TutorialSection.replay(steps), 0) != null;

  /// Chỉ lại các bước này, bao nhiêu lần cũng được.
  void replay(List<TutorialStep> steps) {
    if (state == null) state = _runFrom(TutorialSection.replay(steps), 0);
  }

  /// Sang bước kế chưa làm. Trả về quà khi vừa xong cả mục.
  TutorialGift? advance() {
    final run = state!;
    state = _runFrom(run.section, run.index + 1);
    return state == null ? _finish(run.section, isSkipped: false) : null;
  }

  /// Xem lại bước hiện tại sau khi tiến trình đổi: có thể đã làm xong, hoặc
  /// tới lượt nâng tướng khác.
  TutorialGift? refresh() {
    final run = state!;
    state = _runFrom(run.section, run.index);
    return state == null ? _finish(run.section, isSkipped: false) : null;
  }

  /// Bỏ qua cả mục mà vẫn nhận đủ tướng và quà.
  TutorialGift skip() {
    final section = state!.section;
    state = null;
    return _finish(section, isSkipped: true);
  }

  TutorialRun? _runFrom(TutorialSection section, int from) {
    for (var i = from; i < section.steps.length; i++) {
      final step = section.steps[i];
      if (step.trainTo case final target?) {
        final level = target == TutorialStep.nextEnemy
            ? _facts.nextEnemyLevel
            : target;
        final hero = _facts.nextToTrain(level);
        if (hero == null) continue;
        final isFive = level - hero.owned.level >= 5;
        return TutorialRun(
          section,
          i,
          step.copyWith(
            spot: isFive ? 'train.five' : 'train.one',
            route: AppRoutes.heroTraining,
            argument: hero.id,
            opensRoute: true,
          ),
        );
      }
      if (step.done?.isMet(_facts) ?? false) continue;
      const picks = {
        TutorialStep.cappedHero,
        TutorialStep.strongestHero,
        TutorialStep.starHero,
      };
      if (picks.contains(step.argument)) {
        final hero = switch (step.argument) {
          TutorialStep.cappedHero => _facts.cappedHero,
          TutorialStep.starHero => _facts.starHero,
          _ => _facts.strongestHero,
        };
        if (hero == null) continue;
        return TutorialRun(section, i, step.copyWith(argument: hero.id));
      }
      return TutorialRun(section, i, step);
    }
    return null;
  }

  TutorialGift _finish(TutorialSection section, {required bool isSkipped}) {
    if (section.isReplay) return (section: section, reward: Reward.none);
    // Người đã tự làm hết thì mục không chạy, nhưng quà đầu mục vẫn phải có.
    final started = ref.read(gameSaveProvider).read(tutorialSlice).started;
    final reward = started.contains(section.id)
        ? section.gift
        : section.startGift + section.gift;
    final heroes = ref.read(heroesProvider);
    ref.read(gameSaveProvider.notifier).commit((draft) {
      draft.update(
        tutorialSlice,
        (progress) => progress.copyWith(
          started: {...progress.started, section.id},
          finished: {...progress.finished, section.id},
        ),
      );
      final granter = ref.read(rewardGranterProvider);
      if (isSkipped) {
        final roster = draft.read(rosterSlice);
        final missing = [
          for (final id in section.skipHeroes)
            if (!roster.owns(id)) id,
        ];
        if (missing.isNotEmpty) {
          granter.grant(draft, Reward(heroes: missing));
          draft.update(lineupsSlice, (lineups) {
            var team = lineups.of(LineupKind.campaign);
            for (final id in missing) {
              final slot = team.freeSlotFor(heroes[id]!.role);
              if (slot != null) team = team.place(id, slot);
            }
            return lineups.withLineup(LineupKind.campaign, team);
          });
        }
      }
      granter.grant(draft, reward);
    });
    return (section: section, reward: reward);
  }
}
