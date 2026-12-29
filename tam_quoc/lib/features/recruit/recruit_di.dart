import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/game_resource.dart';
import '../../core/entities/resource_bag.dart';
import '../../core/random/game_random.dart';
import '../../core/time/game_day.dart';
import '../battle/battle_di.dart';
import '../heroes/heroes_di.dart';
import '../inventory/inventory_di.dart';
import 'data/recruit_codecs.dart' as codecs;
import 'domain/entities/recruit_rules.dart';
import 'domain/entities/recruit_state.dart';
import 'domain/services/recruiter.dart';

const recruitSlice = codecs.recruitSlice;

final recruitRulesProvider = Provider<RecruitRules>(
  (ref) => throw StateError('recruitRulesProvider must be overridden'),
);

final recruiterProvider = Provider<Recruiter>(
  (ref) => Recruiter(
    ref.watch(recruitRulesProvider),
    ref.watch(heroesProvider).values,
  ),
);

final recruitProvider = Provider<RecruitState>(
  (ref) =>
      ref.watch(gameSaveProvider.select((save) => save.read(recruitSlice))),
);

/// Còn lượt miễn phí của hôm nay.
final hasFreeDrawProvider = Provider<bool>(
  (ref) => ref
      .watch(todayProvider)
      .startsAfter(GameDay(ref.watch(recruitProvider).freeDay)),
);

/// Tướng tâm điểm của kỳ này và số ngày còn lại.
final focusHeroProvider = Provider<({String heroId, int daysLeft})>((ref) {
  final rules = ref.watch(recruitRulesProvider);
  final day = ref.watch(todayProvider).number;
  return (
    heroId:
        rules.focusHeroes[day ~/ rules.focusDays % rules.focusHeroes.length],
    daysLeft: rules.focusDays - day % rules.focusDays,
  );
});

final hasRecruitMilestoneProvider = Provider<bool>((ref) {
  final state = ref.watch(recruitProvider);
  final draws = ref.watch(recruitRulesProvider).milestoneDraws;
  return state.total ~/ draws > state.claimedMilestones;
});

enum RecruitStand { premium, focus }

/// Một lượt vừa rút, để màn kết quả lật thẻ.
class DrawnHeroes {
  const DrawnHeroes(this.stand, this.heroes);

  final RecruitStand stand;
  final List<String> heroes;
}

final recruitControllerProvider = Provider<RecruitController>(
  RecruitController.new,
);

class RecruitController {
  RecruitController(this._ref);

  final Ref _ref;

  /// Lượt rút 1 miễn phí mỗi ngày chỉ có ở đài Cao Cấp.
  bool isFree(RecruitStand stand, int count) =>
      count == 1 &&
      stand == RecruitStand.premium &&
      _ref.read(hasFreeDrawProvider);

  ResourceBag costOf(RecruitStand stand, int count) => isFree(stand, count)
      ? ResourceBag.empty
      : ResourceBag({GameResource.recruitOrder: count});

  /// Số lệnh còn thiếu và số ngọc để đổi cho đủ. Null khi không thiếu hoặc
  /// không đủ ngọc.
  ({int orders, int jade})? exchangeFor(RecruitStand stand, int count) {
    final wallet = _ref.read(walletProvider);
    final orders = wallet.missingFor(
      costOf(stand, count),
    )[GameResource.recruitOrder];
    final jade = orders * _ref.read(recruitRulesProvider).orderJade;
    if (orders <= 0 || wallet[GameResource.jade] < jade) return null;
    return (orders: orders, jade: jade);
  }

  /// Trừ lệnh, rút và nhận tướng trong cùng một lần lưu. Null khi thiếu lệnh.
  /// [usesJade] là người chơi đã đồng ý đổi ngọc lấy phần lệnh còn thiếu.
  DrawnHeroes? draw(RecruitStand stand, int count, {bool usesJade = false}) {
    final exchange = usesJade ? exchangeFor(stand, count) : null;
    final cost = exchange == null
        ? costOf(stand, count)
        : ResourceBag({
            GameResource.recruitOrder: count - exchange.orders,
            GameResource.jade: exchange.jade,
          });
    final isFreeDraw = isFree(stand, count);
    return _ref.read(gameSaveProvider.notifier).commit((draft) {
      final wallet = draft.read(walletSlice);
      if (!wallet.covers(cost)) return null;
      final before = draft.read(recruitSlice);
      final roster = draft.read(rosterSlice);
      final rules = _ref.read(recruitRulesProvider);
      final promised = count == 1
          ? (before.total == 0 ? rules.firstSingle : const <String>[])
          : (before.hasDrawnTen ? const <String>[] : rules.firstTen);
      final result = _ref
          .read(recruiterProvider)
          .draw(
            before,
            count,
            GameRandom(_ref.read(randomProvider).nextInt(0x7FFFFFFF)),
            focus: stand == RecruitStand.focus
                ? _ref.read(focusHeroProvider).heroId
                : null,
            sure: [
              for (final id in promised)
                if (!roster.owns(id)) id,
            ],
          );
      draft
        ..write(walletSlice, wallet.spend(cost))
        ..write(rosterSlice, roster.recruit(result.heroes))
        ..write(
          recruitSlice,
          isFreeDraw
              ? result.state.copyWith(freeDay: _ref.read(todayProvider).number)
              : result.state,
        );
      _ref.read(activityTrackerProvider)(draft, Activity.recruit, count);
      return DrawnHeroes(stand, result.heroes);
    });
  }

  bool claimMilestone() => _ref.read(gameSaveProvider.notifier).commit((draft) {
    final state = draft.read(recruitSlice);
    final rules = _ref.read(recruitRulesProvider);
    if (state.total ~/ rules.milestoneDraws <= state.claimedMilestones) {
      return false;
    }
    draft.write(
      recruitSlice,
      state.copyWith(claimedMilestones: state.claimedMilestones + 1),
    );
    _ref.read(rewardGranterProvider).grant(draft, rules.milestoneReward);
    return true;
  });
}
