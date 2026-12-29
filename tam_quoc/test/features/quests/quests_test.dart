import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/activity.dart';
import 'package:tam_quoc/core/entities/game_feature.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/profile/profile_di.dart';
import 'package:tam_quoc/features/quests/domain/entities/quest_book.dart';
import 'package:tam_quoc/features/quests/quests_di.dart';

import '../../support/fakes.dart';
import '../../support/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;
  late DateTime now;

  setUp(() async {
    rootBundle.clear();
    now = DateTime(2027, 1, 5, 9); // thứ Ba
    game = ProviderContainer(
      overrides: [
        ...await testOverrides(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(game.dispose);
    clearStages(game, 20);
  });

  QuestController quests() => game.read(questControllerProvider);
  QuestBoard board(QuestBoardKind kind) => game.read(questBoardProvider(kind));
  void did(Activity activity, [int count = 1]) => game
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) => game.read(activityTrackerProvider)(draft, activity, count),
      );
  void goTo(DateTime time) {
    now = time;
    game.invalidate(todayProvider);
  }

  void finishAll(QuestPeriod period) {
    for (final task in game.read(questBookProvider).tasks[period]!) {
      did(task.activity, task.need);
    }
  }

  test('không cần xem video cũng đủ 100 điểm, có 5 rương', () {
    final book = game.read(questBookProvider);
    for (final period in QuestPeriod.values) {
      final tasks = book.tasks[period]!;
      final points = tasks
          .where((task) => task.activity != Activity.video)
          .fold(0, (sum, task) => sum + task.points);
      expect(points, 100);
      expect(tasks.map((task) => task.key).toSet(), hasLength(tasks.length));
      expect(book.chests[period], hasLength(5));
    }
    expect(book.chapters, hasLength(Stage.chapterCount));
    for (final chapter in book.chapters) {
      expect(chapter, hasLength(5));
      expect(chapter.map((goal) => goal.key).toSet(), hasLength(5));
    }
    expect(book.chapters.last.last.need, Stage.count);
  });

  test('làm xong mới nhận được, và chỉ nhận một lần', () {
    expect(quests().claim(QuestBoardKind.daily, 'battle'), isNull);
    did(Activity.battle);
    final exp = game.read(profileProvider).exp;
    expect(quests().claim(QuestBoardKind.daily, 'battle'), isNotNull);
    expect(quests().claim(QuestBoardKind.daily, 'battle'), isNull);
    expect(board(QuestBoardKind.daily).points, 20);
    expect(game.read(profileProvider).exp, exp + 20);
  });

  test('đủ điểm mới mở được rương, mỗi rương một lần', () {
    expect(quests().openChest(QuestBoardKind.daily, 0), isNull);
    finishAll(QuestPeriod.daily);
    for (final row in board(QuestBoardKind.daily).rows) {
      quests().claim(QuestBoardKind.daily, row.key);
    }
    expect(board(QuestBoardKind.daily).points, 110);
    final jade = game.read(walletProvider)[GameResource.jade];
    for (var chest = 0; chest < 5; chest++) {
      expect(quests().openChest(QuestBoardKind.daily, chest), isNotNull);
      expect(quests().openChest(QuestBoardKind.daily, chest), isNull);
    }
    expect(quests().openChest(QuestBoardKind.daily, 5), isNull);
    expect(game.read(walletProvider)[GameResource.jade], jade + 100);
    expect(board(QuestBoardKind.daily).hasNews, isFalse);
  });

  test('sang ngày thì bảng ngày làm lại, bảng tuần giữ tới thứ Hai', () {
    did(Activity.battle, 20);
    quests()
      ..claim(QuestBoardKind.daily, 'battle')
      ..claim(QuestBoardKind.weekly, 'battle');
    goTo(DateTime(2027, 1, 6));
    expect(board(QuestBoardKind.daily).points, 0);
    expect(quests().claim(QuestBoardKind.daily, 'battle'), isNull);
    expect(board(QuestBoardKind.weekly).points, 25);
    goTo(DateTime(2027, 1, 10, 23, 59));
    expect(board(QuestBoardKind.weekly).points, 25);
    goTo(DateTime(2027, 1, 11));
    expect(board(QuestBoardKind.weekly).points, 0);
    expect(quests().claim(QuestBoardKind.weekly, 'battle'), isNull);
    did(Activity.battle, 20);
    expect(quests().claim(QuestBoardKind.weekly, 'battle'), isNotNull);
  });

  test('chỉnh giờ lùi thì không nhận lại được', () {
    did(Activity.battle, 20);
    quests()
      ..claim(QuestBoardKind.daily, 'battle')
      ..claim(QuestBoardKind.weekly, 'battle');
    goTo(DateTime(2027, 1, 4, 9));
    expect(quests().claim(QuestBoardKind.daily, 'battle'), isNull);
    expect(quests().claim(QuestBoardKind.weekly, 'battle'), isNull);
  });

  test('việc của tính năng chưa mở thì khóa', () {
    clearStages(game, 7);
    did(Activity.arena, 5);
    final row = board(QuestBoardKind.daily).rows
        .firstWhere((row) => row.key == 'arena');
    expect(row.lockedBy, GameFeature.arena);
    expect(quests().claim(QuestBoardKind.daily, 'arena'), isNull);
  });

  test('xong đủ mục tiêu và rương của chương thì sang chương kế', () {
    game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.write(
            questSlice,
            const QuestLog(storyClaims: {'gear.5', 'breakthrough.1'}),
          ),
        );
    expect(board(QuestBoardKind.story).points, 40);
    final orders = game.read(walletProvider)[GameResource.recruitOrder];
    expect(
      quests()
          .claim(QuestBoardKind.story, 'stage.5')!
          .resources[GameResource.recruitOrder],
      2,
    );
    expect(game.read(walletProvider)[GameResource.recruitOrder], orders + 2);
    expect(quests().claim(QuestBoardKind.story, 'heroes.8'), isNull);
    game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.update(
            rosterSlice,
            (roster) => roster.recruit(const [
              'truong_phi',
              'trieu_van',
              'quach_gia',
              'quan_vu',
              'tao_thao',
              'ma_sieu',
              'chu_du',
              'cam_ninh',
            ]),
          ),
        );
    quests()
      ..claim(QuestBoardKind.story, 'heroes.8')
      ..claim(QuestBoardKind.story, 'stage.15');
    for (var chest = 0; chest < 5; chest++) {
      quests().openChest(QuestBoardKind.story, chest);
    }
    expect(game.read(questLogProvider).chapter, 1);
    expect(board(QuestBoardKind.story).points, 0);
    final again = questSlice.decode(
      questSlice.encode(game.read(questLogProvider)),
    );
    expect(again.chapter, 1);
  });

  test('hết 20 chương thì bảng cốt truyện trống, không lỗi', () {
    game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.write(
            questSlice,
            const QuestLog(chapter: Stage.chapterCount),
          ),
        );
    expect(board(QuestBoardKind.story).rows, isEmpty);
    expect(board(QuestBoardKind.story).hasNews, isFalse);
    expect(quests().openChest(QuestBoardKind.story, 0), isNull);
  });

  test('thưởng có đủ thứ để hiện', () {
    for (final chest in game.read(questBookProvider).storyChests) {
      expect(chest.fixed.isEmpty && chest.idleMinutes == 0, isFalse);
    }
  });
}
