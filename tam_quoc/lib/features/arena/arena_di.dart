import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_strings.dart';
import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/reward.dart';
import '../../core/storage/game_save.dart';
import '../battle/battle_di.dart';
import '../battle/domain/entities/battle_mission.dart';
import '../battle/domain/entities/lineup.dart';
import '../campaign/campaign_di.dart';
import '../heroes/heroes_di.dart';
import '../inventory/inventory_di.dart';
import '../mail/mail_di.dart';
import 'data/arena_codecs.dart' as codecs;
import 'domain/entities/arena.dart';
import 'domain/services/arena_rivals.dart';

const arenaSlice = codecs.arenaSlice;

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final arenaRulesProvider = Provider<ArenaRules>(
  (ref) => throw StateError('arenaRulesProvider must be overridden'),
);

final arenaSeasonProvider = Provider<ArenaSeason?>(
  (ref) => ref
      .watch(gameSaveProvider.select((save) => save.read(arenaSlice)))
      .season,
);

final arenaRivalsProvider = Provider<ArenaRivals>(
  (ref) => ArenaRivals(
    ref.watch(arenaRulesProvider),
    ref.watch(heroesProvider).values,
    AppStrings.arenaNames,
  ),
);

const _turnKey = 'arena';

/// Lượt võ đài thêm mỗi ngày. App nối với quyền VIP.
final arenaBonusProvider = Provider<int>((ref) => 0);

final arenaTurnsProvider = Provider<int>((ref) {
  final bonus = ref.watch(arenaBonusProvider);
  final left =
      ref.watch(arenaRulesProvider).turns +
      bonus -
      ref.watch(dailyProvider).of(_turnKey);
  return left < 0 ? 0 : left;
});

final arenaControllerProvider = Provider<ArenaController>(ArenaController.new);

class ArenaController {
  ArenaController(this._ref);

  final Ref _ref;

  bool get _isFirst =>
      (_ref.read(activityProvider).total[Activity.arena] ?? 0) == 0;

  /// Mở mùa đầu khi người chơi vào võ đài.
  void enter() {
    if (_ref.read(arenaSeasonProvider) == null) _open();
  }

  /// Mùa đã hết thì gửi thưởng qua thư và mở mùa mới.
  void closeSeason() {
    final season = _ref.read(arenaSeasonProvider);
    final rules = _ref.read(arenaRulesProvider);
    if (season == null || !season.isOver(_ref.read(todayProvider), rules)) {
      return;
    }
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      // Không đấu trận nào thì mùa đó không có thưởng.
      if (season.fights > 0) {
        _ref
            .read(mailControllerProvider)
            .send(
              draft,
              title: AppStrings.arenaPrizeTitle,
              text: AppStrings.arenaPrizeText(season.rank),
              reward: rules.prizeFor(season.rank),
            );
      }
      draft.write(arenaSlice, const codecs.ArenaSave());
    });
    _open();
  }

  void _open() {
    final squad = _squad;
    if (squad.isEmpty) return;
    final levels = squad.heroes.values.map((hero) => hero.owned.level);
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      final lineups = draft.read(lineupsSlice);
      // Lần đầu lấy luôn đội đánh ải, khỏi bắt xếp lại.
      if (lineups.of(LineupKind.arena).isEmpty) {
        draft.write(
          lineupsSlice,
          lineups.withLineup(LineupKind.arena, lineups.of(LineupKind.campaign)),
        );
      }
      _write(
        draft,
        ArenaSeason.open(
          day: _ref.read(todayProvider),
          seed: _ref.read(randomProvider).nextInt(1 << 30),
          power: squad.power,
          level: levels.reduce((a, b) => a + b) ~/ levels.length,
          size: _ref.read(arenaRulesProvider).size,
        ),
      );
    });
  }

  void shuffle() => _ref.read(gameSaveProvider.notifier).commit((draft) {
    final season = draft.read(arenaSlice).season;
    if (season != null) _write(draft, season.shuffle());
  });

  Squad get _squad {
    final own = _ref.read(squadProvider(LineupKind.arena));
    return own.isEmpty ? _ref.read(squadProvider(LineupKind.campaign)) : own;
  }

  /// Trận với người đang ngồi ở [seat]; null khi hết lượt.
  BattleMission? missionAgainst(int seat) {
    final season = _ref.read(arenaSeasonProvider);
    if (season == null || _ref.read(arenaTurnsProvider) == 0) return null;
    final rival = _ref.read(arenaRivalsProvider).build(season, seat);
    return BattleMission(
      title: AppStrings.arena,
      ally: _squad.sideNamed(_ref.read(playerNameProvider)),
      enemy: BattleSide(
        name: rival.name,
        power: rival.power,
        members: rival.members,
      ),
      settle: (report) {
        final reward = report.isWin
            ? _ref.read(bountyRewardProvider)(
                _ref.read(arenaRulesProvider).winBounty,
              )
            : Reward.none;
        _ref.read(gameSaveProvider.notifier).commit((draft) {
          // Lần đầu là để học, không tốn lượt.
          if (!_isFirst) _ref.read(dailyMarkerProvider)(draft, _turnKey);
          _ref.read(activityTrackerProvider)(draft, Activity.arena);
          final now = draft.read(arenaSlice).season ?? season;
          _write(draft, now.settle(seat, isWin: report.isWin));
          _ref.read(rewardGranterProvider).grant(draft, reward);
        });
        final canRetry = !report.isWin && missionAgainst(seat) != null;
        return BattleOutcome(
          reward: reward,
          leaveLabel: AppStrings.leaveArena,
          retry: canRetry ? () => missionAgainst(seat)! : null,
        );
      },
    );
  }

  void _write(SaveDraft draft, ArenaSeason season) =>
      draft.write(arenaSlice, codecs.ArenaSave(season));
}
