import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_routes.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/widgets/route_watcher.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/story/story_di.dart';

import '../../support/fakes.dart';
import '../../support/town.dart';

void main() {
  late List<Override> overrides;

  setUpAll(loadGameFonts);

  setUp(() async {
    rootBundle.clear();
    overrides = await testOverrides();
  });

  test('chương nào cũng có thoại của đúng trùm, và mọi người nói đều có', () {
    final game = ProviderContainer.test(overrides: overrides);
    final story = game.read(storyProvider);
    final map = game.read(campaignMapProvider);
    expect(story, hasLength(map.chapters.length));
    for (final (index, chapter) in story.indexed) {
      final boss = map.chapterStages(Difficulty.normal, index + 1).last.bossId;
      final speakers = {for (final line in chapter.talk) ?line.heroId};
      expect(speakers, contains(boss));
      expect(game.read(heroesProvider).keys, containsAll(speakers));
    }
  });

  test('chỉ trùm mức Thường có thoại và lời kết', () {
    final game = ProviderContainer.test(overrides: overrides);
    clearStages(game, 9);
    final map = game.read(campaignMapProvider);
    final campaign = game.read(campaignControllerProvider);
    int? storyOf(Difficulty difficulty, int number) =>
        campaign.missionFor(map.stage(difficulty, number)).storyChapter;
    expect(storyOf(Difficulty.normal, 9), isNull);
    expect(storyOf(Difficulty.normal, 10), 1);
    expect(storyOf(Difficulty.hard, 10), isNull);

    final boss = campaign.missionFor(map.stage(Difficulty.normal, 10));
    final outcome = boss.settle(
      BattleEngine.run(
        allies: boss.enemy.members,
        enemies: campaign
            .missionFor(map.stage(Difficulty.normal, 1))
            .enemy
            .members,
        seed: 1,
      ),
    );
    expect(outcome.leaveRoute, AppRoutes.chapterEnd);
    expect(outcome.leaveArgument, 1);
  });

  group('màn hình', () {
    Future<ProviderContainer> start(WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(overrides: overrides, child: const TamQuocApp()),
      );
      await tester.pump();
      await tester.tap(find.text(AppStrings.tapToStart));
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(tester.element(find.byType(TamQuocApp)));
    }

    void open(WidgetTester tester, String route, [Object? argument]) {
      tester.state<NavigatorState>(find.byType(Navigator))
        ..popUntil((route) => route.isFirst)
        ..pushNamed(route, arguments: argument);
    }

    for (final (name, size, padding) in const [
      ('iPhone 17', Size(402, 874), EdgeInsets.only(top: 62, bottom: 34)),
      ('iPhone SE', Size(375, 667), EdgeInsets.only(top: 20)),
      ('Android nhỏ', Size(360, 640), EdgeInsets.only(top: 24)),
      ('iPad', Size(768, 1024), EdgeInsets.only(top: 24, bottom: 20)),
    ]) {
      testWidgets('đọc hết mười chương trên $name', (tester) async {
        setScreen(tester, size, padding: padding);
        final game = await start(tester);
        final map = game.read(campaignMapProvider);
        final campaign = game.read(campaignControllerProvider);
        for (final (index, story) in game.read(storyProvider).indexed) {
          final chapter = index + 1;
          open(tester, AppRoutes.chapterIntro, chapter);
          await tester.pumpAndSettle();
          expect(find.text(story.intro), findsOneWidget);

          final boss = map.chapterStages(Difficulty.normal, chapter).last;
          open(tester, AppRoutes.bossTalk, campaign.missionFor(boss));
          await tester.pumpAndSettle();
          for (final line in story.talk) {
            expect(find.text(line.text), findsOneWidget);
            if (line != story.talk.last) {
              await tester.tap(find.text(AppStrings.next));
              await tester.pumpAndSettle();
            }
          }
          expect(find.text(AppStrings.enterBattle), findsOneWidget);

          open(tester, AppRoutes.chapterEnd, chapter);
          await tester.pumpAndSettle();
          expect(find.text(story.ending), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
        clearStages(game, Stage.count);
        open(tester, AppRoutes.story);
        await tester.pumpAndSettle();
        final last = find.text(map.chapters.last);
        await tester.ensureVisible(last);
        await tester.tap(last);
        await tester.pumpAndSettle();
        expect(find.text(game.read(storyProvider).last.ending), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('chưa qua trùm thì không lộ lời kết', (tester) async {
      final game = await start(tester);
      open(tester, AppRoutes.story);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.endingAfter('1-10')), findsOneWidget);
      await tester.tap(find.text('Khăn Vàng Nổi Dậy'));
      await tester.pumpAndSettle();
      expect(find.text(game.read(storyProvider)[1].intro), findsNothing);
    });

    testWidgets('kết chương dẫn sang lời dẫn chương sau rồi về bản đồ', (
      tester,
    ) async {
      final game = await start(tester);
      open(tester, AppRoutes.chapterEnd, 1);
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.chapter(2)));
      await tester.pumpAndSettle();
      expect(find.text(game.read(storyProvider)[1].intro), findsOneWidget);
      await tester.tap(find.text(AppStrings.enterChapter));
      await tester.pumpAndSettle();
      expect(game.read(routeWatcherProvider).isAtHome, isTrue);
    });
  });
}
