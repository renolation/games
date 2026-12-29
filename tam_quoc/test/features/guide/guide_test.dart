import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_routes.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_feature.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/core/widgets/route_watcher.dart';
import 'package:tam_quoc/features/arena/arena_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/guide/domain/entities/guide_book.dart';
import 'package:tam_quoc/features/guide/guide_di.dart';
import 'package:tam_quoc/features/heroes/domain/entities/gear.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/recruit/recruit_di.dart';
import 'package:tam_quoc/features/tower/tower_di.dart';
import 'package:tam_quoc/features/tutorial/tutorial_di.dart';

import '../../support/fakes.dart';
import '../../support/town.dart';

void main() {
  late List<Override> overrides;

  setUpAll(loadGameFonts);

  setUp(() async {
    rootBundle.clear();
    overrides = await testOverrides();
  });

  void setWallet(ProviderContainer game, Map<GameResource, int> amounts) => game
      .read(gameSaveProvider.notifier)
      .commit((draft) => draft.write(walletSlice, ResourceBag(amounts)));

  final everything = {
    for (final resource in GameResource.values) resource: 5000000,
  };

  group('nội dung', () {
    late ProviderContainer game;
    late Map<String, GuideTopic> topics;

    setUp(() {
      game = ProviderContainer.test(overrides: overrides);
      topics = {
        for (final group in game.read(guideBookProvider))
          for (final topic in group.topics) topic.id: topic,
      };
    });

    test('các con số khớp với luật và dữ liệu', () {
      final economy = game.read(heroEconomyProvider);
      final pity = game.read(recruitRulesProvider).pity;
      final arena = game.read(arenaRulesProvider);
      for (final (id, fact) in [
        ('loop', 'có ${Stage.perChapter} ải'),
        ('recruit', 'Đủ $pity lượt'),
        ('formation', 'tối đa ${Lineup.maxHeroes} tướng'),
        ('stuck', 'cả ${Lineup.maxHeroes} tướng'),
        ('turns', 'nhất ${BattleEngine.maxRounds} vòng'),
        ('gear', 'mặc ${GearSlot.values.length} món'),
        (
          'breakthrough',
          'cấp ${economy.breakthroughs.take(3).map((b) => b.from).join(', ')}',
        ),
        ('stars', 'tối đa ${economy.starCopies.length + 1} sao'),
        ('idle', '${game.read(idleRulesProvider).capacity.inHours} giờ'),
        ('tower', 'có ${game.read(towerRulesProvider).turns} lượt'),
        ('arena', 'có ${arena.turns} lượt'),
        ('arena', 'dài ${arena.seasonDays} ngày'),
      ]) {
        expect(topics[id]!.text, contains(fact), reason: id);
      }
    });

    test('mốc mở khóa khớp với tính năng', () {
      for (final (id, feature) in [
        ('gear', GameFeature.equipment),
        ('idle', GameFeature.idle),
        ('quests', GameFeature.quests),
        ('camp', GameFeature.camp),
        ('tower', GameFeature.tower),
        ('dailyBoss', GameFeature.dailyBoss),
        ('pass', GameFeature.pass),
        ('arena', GameFeature.arena),
        ('dispatch', GameFeature.dispatch),
        ('puzzles', GameFeature.puzzle),
      ]) {
        expect(topics[id]!.unlockStage, feature.unlockStage, reason: id);
      }
    });

    test('không nhắc tới nạp tiền hay VIP', () {
      final paid = RegExp('VIP|nạp|trả tiền|mua gói', caseSensitive: false);
      for (final topic in topics.values) {
        expect('${topic.title} ${topic.text}', isNot(matches(paid)));
      }
    });
  });

  group('nên làm bây giờ', () {
    test('đi đúng thứ tự: kho, đột phá, đồ, chiêu mộ, lên cấp, đánh', () {
      var now = DateTime(2026, 5, 4, 8);
      final game = ProviderContainer.test(
        overrides: [...overrides, clockProvider.overrideWithValue(() => now)],
      );
      AdviceKind kind() {
        game.invalidate(adviceProvider);
        return game.read(adviceProvider).kind;
      }

      clearStages(game, 9);
      setWallet(game, const {});
      expect(kind(), AdviceKind.fight);
      setWallet(game, {GameResource.gold: 1000, GameResource.exp: 1000});
      expect(kind(), AdviceKind.train);
      setWallet(game, {...everything, GameResource.recruitOrder: 10});
      expect(kind(), AdviceKind.recruit);
      game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) =>
                draft.update(armorySlice, (armory) => armory.add(['weapon_1'])),
          );
      expect(kind(), AdviceKind.gear);
      game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) => draft.update(
              rosterSlice,
              (roster) => roster.update(
                'trieu_van',
                (hero) => hero.copyWith(level: 20),
              ),
            ),
          );
      expect(kind(), AdviceKind.breakthrough);
      now = now.add(const Duration(hours: 7));
      expect(kind(), AdviceKind.idle);
    });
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

    Future<void> open(WidgetTester tester, String topic) async {
      tester.state<NavigatorState>(find.byType(Navigator))
        ..popUntil((route) => route.isFirst)
        ..pushNamed(AppRoutes.guide, arguments: topic);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    Future<void> tap(WidgetTester tester, Finder target) async {
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pump();
    }

    testWidgets('mọi nút Tới mở được, mọi Chỉ Tôi Làm chỉ đúng nút', (
      tester,
    ) async {
      final game = await start(tester);
      clearStages(game, 90);
      setWallet(game, everything);
      game.read(gameSaveProvider.notifier).commit((draft) {
        draft.update(rosterSlice, (roster) {
          return roster.update(
            'trieu_van',
            (hero) => hero.copyWith(level: 20, copies: 1),
          );
        });
      });
      final finished = game.read(gameSaveProvider).read(tutorialSlice).finished;
      final wallet = game.read(walletProvider);
      for (final group in game.read(guideBookProvider)) {
        for (final topic in group.topics) {
          await open(tester, topic.id);
          expect(find.text(topic.text), findsOneWidget);
          if (topic.place == null) {
            expect(find.text(AppStrings.goTo), findsOneWidget);
            continue;
          }
          await tap(tester, find.text(AppStrings.goTo).last);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.text(topic.text), findsNothing, reason: topic.id);
          if (topic.steps.isEmpty) continue;

          await open(tester, topic.id);
          await tap(tester, find.text(AppStrings.showMe));
          for (final step in topic.steps) {
            // Đợi màn mở xong; nút thiếu thì bước tự qua và dòng chữ mất.
            for (var i = 0; i < 8; i++) {
              await tester.pump(const Duration(milliseconds: 100));
            }
            expect(
              find.text(step.text),
              findsOneWidget,
              reason: '${topic.id}: ${step.spot}',
            );
            await tester.tapAt(const Offset(400, 300));
            await tester.pump(const Duration(milliseconds: 20));
          }
          expect(game.read(tutorialProvider), isNull);
          await tester.pumpAndSettle();
        }
      }
      expect(
        game.read(gameSaveProvider).read(tutorialSlice).finished,
        finished,
      );
      expect(game.read(walletProvider), wallet);
    });

    testWidgets('chưa mở thì đọc được mà không có nút', (tester) async {
      await start(tester);
      await open(tester, 'tower');
      expect(find.text(AppStrings.opensAfter('2-3')), findsOneWidget);
      expect(find.text(AppStrings.goTo), findsOneWidget);
      expect(find.text(AppStrings.showMe), findsNothing);
    });

    testWidgets('mỗi lần chỉ mở một mục', (tester) async {
      await start(tester);
      await open(tester, 'loop');
      await tap(tester, find.text('Xếp trận'));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.collapse), findsOneWidget);
      await tap(tester, find.text('Trận đấu'));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.collapse), findsNothing);
    });

    for (final (name, size, padding) in const [
      ('iPhone 17', Size(402, 874), EdgeInsets.only(top: 62, bottom: 34)),
      ('iPhone SE', Size(375, 667), EdgeInsets.only(top: 20)),
      ('Android nhỏ', Size(360, 640), EdgeInsets.only(top: 24)),
      ('iPad', Size(768, 1024), EdgeInsets.only(top: 24, bottom: 20)),
    ]) {
      testWidgets('không tràn trên $name', (tester) async {
        setScreen(tester, size, padding: padding);
        final game = await start(tester);
        clearStages(game, 21);
        for (final group in game.read(guideBookProvider)) {
          for (final topic in group.topics) {
            await open(tester, topic.id);
          }
        }
        expect(game.read(routeWatcherProvider).topName, AppRoutes.guide);
      });
    }
  });
}
