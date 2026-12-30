import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/bounty.dart';
import '../../core/entities/game_feature.dart';
import '../../core/entities/reward.dart';
import '../../core/storage/game_save.dart';
import '../camp/camp_di.dart';
import '../camp/domain/entities/camp.dart';
import '../campaign/campaign_di.dart';
import '../heroes/heroes_di.dart';
import '../inventory/inventory_di.dart';
import '../profile/profile_di.dart';
import '../tower/tower_di.dart';
import 'data/quest_codecs.dart' as codecs;
import 'domain/entities/quest_book.dart';

const questSlice = codecs.questSlice;

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final questBookProvider = Provider<QuestBook>(
  (ref) => throw StateError('questBookProvider must be overridden'),
);

final questLogProvider = Provider<QuestLog>(
  (ref) => ref
      .watch(gameSaveProvider.select((save) => save.read(questSlice)))
      .at(ref.watch(todayProvider).week),
);

/// Ba bảng nhiệm vụ, theo thứ tự thẻ trên màn.
enum QuestBoardKind { daily, weekly, story }

/// Một dòng trên bảng.
class QuestRow {
  const QuestRow({
    required this.key,
    required this.now,
    required this.need,
    required this.points,
    required this.isClaimed,
    this.task,
    this.goal,
    this.lockedBy,
  });

  final String key;

  /// Đã làm được bao nhiêu, không vượt quá [need].
  final int now;
  final int need;
  final int points;
  final bool isClaimed;
  final QuestTask? task;
  final StoryGoal? goal;
  final GameFeature? lockedBy;

  bool get canClaim => !isClaimed && lockedBy == null && now >= need;
}

class QuestBoard {
  const QuestBoard({
    required this.rows,
    required this.chests,
    required this.openedChests,
  });

  final List<QuestRow> rows;
  final List<Bounty> chests;
  final Set<int> openedChests;

  int get points =>
      rows.fold(0, (sum, row) => sum + (row.isClaimed ? row.points : 0));

  bool canOpen(int chest) =>
      !openedChests.contains(chest) && points >= QuestBook.pointsAt(chest);

  bool get hasNews =>
      rows.any((row) => row.canClaim) ||
      Iterable<int>.generate(chests.length).any(canOpen);
}

String _chestKey(int chest) => 'chest.$chest';
String _dailyKey(String key) => 'quest.$key';

final questBoardProvider = Provider.family<QuestBoard, QuestBoardKind>((
  ref,
  kind,
) {
  final book = ref.watch(questBookProvider);
  final log = ref.watch(questLogProvider);
  final activity = ref.watch(activityProvider);

  QuestBoard repeating(
    QuestPeriod period,
    Map<Activity, int> counts,
    bool Function(String key) isClaimed,
  ) => QuestBoard(
    rows: [
      for (final task in book.tasks[period]!)
        QuestRow(
          key: task.key,
          now: min(counts[task.activity] ?? 0, task.need),
          need: task.need,
          points: task.points,
          isClaimed: isClaimed(task.key),
          task: task,
          lockedBy: switch (task.feature) {
            final feature? when !ref.watch(featureOpenProvider(feature)) =>
              feature,
            _ => null,
          },
        ),
    ],
    chests: book.chests[period]!,
    openedChests: {
      for (var i = 0; i < book.chests[period]!.length; i++)
        if (isClaimed(_chestKey(i))) i,
    },
  );

  switch (kind) {
    case QuestBoardKind.daily:
      final daily = ref.watch(dailyProvider);
      return repeating(
        QuestPeriod.daily,
        activity.today,
        (key) => daily.has(_dailyKey(key)),
      );
    case QuestBoardKind.weekly:
      return repeating(
        QuestPeriod.weekly,
        activity.thisWeek,
        log.weekClaims.contains,
      );
    case QuestBoardKind.story:
      if (log.chapter >= book.chapters.length) {
        return const QuestBoard(rows: [], chests: [], openedChests: {});
      }
      final goals = book.chapters[log.chapter];
      return QuestBoard(
        rows: [
          for (final goal in goals)
            QuestRow(
              key: goal.key,
              now: min(ref.watch(goalProgressProvider(goal.kind)), goal.need),
              need: goal.need,
              points: 100 ~/ goals.length,
              isClaimed: log.storyClaims.contains(goal.key),
              goal: goal,
            ),
        ],
        chests: book.storyChests,
        openedChests: {
          for (var i = 0; i < book.storyChests.length; i++)
            if (log.storyClaims.contains(_chestKey(i))) i,
        },
      );
  }
});

/// Người chơi đang ở đâu so với từng loại mục tiêu cốt truyện.
final goalProgressProvider = Provider.family<int, GoalKind>((ref, kind) {
  int building(Building building) =>
      ref.watch(featureOpenProvider(GameFeature.camp))
      ? ref.watch(campProvider).levelOf(building)
      : 0;
  return switch (kind) {
    GoalKind.stage => ref.watch(campaignProvider).normalCleared,
    GoalKind.gear => ref.watch(rosterProvider).wornGear.length,
    GoalKind.breakthrough =>
      ref
          .watch(rosterProvider)
          .heroes
          .values
          .fold(0, (sum, hero) => sum + hero.breakthrough),
    GoalKind.heroes => ref.watch(rosterProvider).heroes.length,
    GoalKind.tower => ref.watch(towerProvider),
    GoalKind.hall => building(Building.hall),
    GoalKind.barracks => building(Building.barracks),
    GoalKind.forge => building(Building.forge),
  };
});

/// Có nhiệm vụ hay rương đang chờ nhận.
final hasQuestNewsProvider = Provider<bool>(
  (ref) =>
      ref.watch(featureOpenProvider(GameFeature.quests)) &&
      QuestBoardKind.values.any(
        (kind) => ref.watch(questBoardProvider(kind)).hasNews,
      ),
);

/// Báo điểm nhiệm vụ ngày vừa nhận. App nối với Chiến Lệnh và điểm VIP.
final dailyPointsListenerProvider = Provider<void Function(SaveDraft, int)>(
  (ref) => (_, _) {},
);

final questControllerProvider = Provider<QuestController>(QuestController.new);

class QuestController {
  QuestController(this._ref);

  final Ref _ref;

  /// Nhận một nhiệm vụ. Null khi chưa làm xong hoặc đã nhận.
  Reward? claim(QuestBoardKind kind, String key) {
    final row = _ref
        .read(questBoardProvider(kind))
        .rows
        .where((row) => row.key == key)
        .firstOrNull;
    if (row == null || !row.canClaim) return null;
    final reward = kind == QuestBoardKind.story
        ? _ref.read(questBookProvider).goalReward
        : Reward.none;
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      _mark(draft, kind, key);
      _ref.read(activityTrackerProvider)(draft, Activity.quest);
      _ref.read(rewardGranterProvider).grant(draft, reward);
      if (kind == QuestBoardKind.daily) {
        _ref.read(dailyPointsListenerProvider)(draft, row.points);
      }
      // Mỗi điểm hoạt động cũng là một kinh nghiệm chúa công.
      draft.update(
        profileSlice,
        (profile) => profile.copyWith(exp: profile.exp + row.points),
      );
    });
    return reward;
  }

  /// Mở rương mốc điểm. Null khi chưa đủ điểm hoặc đã mở.
  Reward? openChest(QuestBoardKind kind, int chest) {
    final board = _ref.read(questBoardProvider(kind));
    if (chest >= board.chests.length || !board.canOpen(chest)) return null;
    final reward = _ref.read(bountyRewardProvider)(board.chests[chest]);
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      _mark(draft, kind, _chestKey(chest));
      _ref.read(rewardGranterProvider).grant(draft, reward);
    });
    return reward;
  }

  void _mark(SaveDraft draft, QuestBoardKind kind, String key) {
    switch (kind) {
      case QuestBoardKind.daily:
        _ref.read(dailyMarkerProvider)(draft, _dailyKey(key));
      case QuestBoardKind.weekly:
        draft.write(questSlice, _ref.read(questLogProvider).claimWeekly(key));
      case QuestBoardKind.story:
        final log = _ref.read(questLogProvider);
        final book = _ref.read(questBookProvider);
        draft.write(
          questSlice,
          log.claimStory(
            key,
            total: book.chapters[log.chapter].length + book.storyChests.length,
          ),
        );
    }
  }
}
