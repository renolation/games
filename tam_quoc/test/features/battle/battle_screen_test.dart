import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/audio/game_audio.dart';
import 'package:tam_quoc/core/constants/app_routes.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/core/settings/game_settings.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_member.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_mission.dart';
import 'package:tam_quoc/features/battle/presentation/game/battle_director.dart';
import 'package:tam_quoc/features/battle/presentation/game/battle_game.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/heroes/presentation/hero_training_screen.dart';
import 'package:tam_quoc/features/inventory/inventory_di.dart';

import '../../support/fakes.dart';

void main() {
  late FakeAudio audio;
  late List<Override> overrides;

  setUpAll(loadGameFonts);

  setUp(() async {
    // Kho đệm của rootBundle giữ Future thuộc đồng hồ giả của test trước.
    rootBundle.clear();
    audio = FakeAudio();
    overrides = await testOverrides(audio: audio);
  });

  Future<void> waitForGame(WidgetTester tester) async {
    for (var i = 0; i < 60; i++) {
      // Giải nén ảnh chạy ngoài đồng hồ giả của test.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
      if (find.byType(GameWidget<BattleGame>).evaluate().isNotEmpty && i > 20) {
        break;
      }
    }
  }

  /// Quan Vũ dẫn đội, để có cả phim ultimate.
  BattleMission missionWith(WidgetTester tester) {
    final container = ProviderScope.containerOf(
      tester.element(find.byType(Navigator).first),
    );
    final heroes = container.read(heroesProvider);
    BattleSide side(String name, Map<int, String> slots) => BattleSide(
      name: name,
      power: 1000,
      members: [
        for (final MapEntry(key: slot, value: id) in slots.entries)
          BattleMember(hero: heroes[id]!, slot: slot, level: 30, stars: 1),
      ],
    );
    late final BattleMission mission;
    return mission = BattleMission(
      title: 'Trận thử',
      ally: side('Ta', const {
        2: 'quan_vu',
        4: 'truong_phi',
        6: 'trieu_van',
        8: 'tieu_kieu',
      }),
      enemy: side('Địch', const {2: 'dien_vi', 5: 'hua_chu', 8: 'quach_gia'}),
      settle: (_) => BattleOutcome(retry: () => mission),
    );
  }

  Future<void> enter(
    WidgetTester tester, {
    Size size = const Size(390, 844),
  }) async {
    setScreen(tester, size);
    await tester.pumpWidget(
      ProviderScope(overrides: overrides, child: const TamQuocApp()),
    );
    await tester.pump();
    await tester.tap(find.text(AppStrings.tapToStart));
    await tester.pumpAndSettle();
    unawaited(
      tester
          .state<NavigatorState>(find.byType(Navigator).first)
          .pushNamed(AppRoutes.battle, arguments: missionWith(tester)),
    );
    await waitForGame(tester);
  }

  BattleGame gameOf(WidgetTester tester) => tester
      .widget<GameWidget<BattleGame>>(find.byType(GameWidget<BattleGame>))
      .game!;

  void expectSettled(BattleGame game) {
    for (final (index, view) in game.views.indexed) {
      final last = game.report.units[index].last;
      expect(view.vitals, last);
      expect(view.presence, last.health > 0 ? 1 : 0);
      expect(view.offset, Offset.zero);
    }
  }

  testWidgets('diễn trọn trận rồi báo kết quả', (tester) async {
    await enter(tester);
    await tester.tap(find.text(AppStrings.battleSpeed(1)));
    final game = gameOf(tester);
    final result = find.text(
      game.report.isWin ? AppStrings.battleWin : AppStrings.battleLose,
    );
    for (var i = 0; i < 4000 && result.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 60));
      if (game.isFilmPlaying.value && i.isEven) {
        await tester.tapAt(const Offset(195, 400));
      }
    }
    expect(result, findsOneWidget);
    expect(
      audio.played,
      containsAll([
        SoundEffect.quanVuSlash,
        SoundEffect.quanVuFilm,
        SoundEffect.quanVuUltimate,
      ]),
    );
    expectSettled(game);
  });

  for (final size in const [Size(360, 640), Size(412, 915), Size(800, 1280)]) {
    testWidgets('bỏ qua, đánh lại, rời trận trên $size', (tester) async {
      await enter(tester, size: size);
      expect(tester.takeException(), isNull);
      await tester.tap(find.text(AppStrings.battleSkip));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      expectSettled(gameOf(tester));

      final first = gameOf(tester);
      await tester.tap(find.text(AppStrings.battleAgain));
      await waitForGame(tester);
      expect(gameOf(tester), isNot(same(first)));
      await tester.tap(find.text(AppStrings.battleSkip));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(find.text(AppStrings.battleLeave));
      await tester.pumpAndSettle();
      expect(find.byType(GameWidget<BattleGame>), findsNothing);
      expect(find.text(AppStrings.challenge), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('thua thì chỉ đúng thứ đang để không, một việc duy nhất', (
    tester,
  ) async {
    await enter(tester);
    final app = ProviderScope.containerOf(
      tester.element(find.byType(Navigator)),
    );
    app
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => app
              .read(rewardGranterProvider)
              .grant(draft, Reward.fromJson(const {'gearChest': 2})),
        );
    final navigator = tester.state<NavigatorState>(find.byType(Navigator))
      ..popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    final mission = missionWith(tester);
    unawaited(
      navigator.pushNamed(
        AppRoutes.battle,
        arguments: BattleMission(
          title: mission.title,
          ally: BattleSide(
            name: 'Ta',
            power: 1,
            members: [
              BattleMember(
                hero: mission.ally.members.first.hero,
                slot: 2,
                level: 1,
                stars: 1,
              ),
            ],
          ),
          enemy: mission.enemy,
          settle: (_) => const BattleOutcome(),
        ),
      ),
    );
    await waitForGame(tester);
    await tester.tap(find.text(AppStrings.battleSkip));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text(AppStrings.battleLose), findsOneWidget);
    expect(find.textContaining('% máu'), findsOneWidget);
    expect(find.text(AppStrings.goTo), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Người mới có vàng và kinh nghiệm: nâng cấp là việc đáng làm nhất.
    expect(find.text(AppStrings.tipTrain), findsOneWidget);
    await tester.tap(find.text(AppStrings.goTo));
    // Trận bên dưới vẫn vẽ nên không đợi được tới lúc đứng yên.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(HeroTrainingScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('chạm khi đang diễn ultimate thì vào thẳng phần đánh', (
    tester,
  ) async {
    await enter(tester);
    final game = gameOf(tester);
    for (var i = 0; i < 1500 && !game.isFilmPlaying.value; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    expect(find.text(AppStrings.battleSkipFilm), findsOneWidget);
    expect(audio.played, isNot(contains(SoundEffect.quanVuUltimate)));
    // Lớp phim cần vài khung hình để vào cây và nhận chạm.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 40));
    }
    await tester.tapAt(const Offset(195, 400));
    await tester.pump(const Duration(milliseconds: 40));
    await tester.pump(const Duration(milliseconds: 40));
    expect(game.isFilmPlaying.value, isFalse);
    expect(audio.stopped, contains(SoundEffect.quanVuFilm));
    expect(audio.played, contains(SoundEffect.quanVuUltimate));
  });

  testWidgets('trùm Ác Mộng của cả mười chương diễn trọn trận', (tester) async {
    await enter(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    final app = ProviderScope.containerOf(
      tester.element(find.byType(Navigator)),
    );
    final map = app.read(campaignMapProvider);
    for (var chapter = 1; chapter <= map.chapters.length; chapter++) {
      final boss = map.chapterStages(Difficulty.nightmare, chapter).last;
      final mission = app.read(campaignControllerProvider).missionFor(boss);
      navigator.popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();
      unawaited(
        navigator.pushNamed(
          AppRoutes.battle,
          arguments: BattleMission(
            title: mission.title,
            ally: mission.enemy,
            enemy: mission.enemy,
            settle: (_) => const BattleOutcome(),
          ),
        ),
      );
      await waitForGame(tester);
      final game = gameOf(tester)..speed = 4;
      for (var i = 0; i < 4000; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        if (find.text(AppStrings.battleLeave).evaluate().isNotEmpty) break;
      }
      expect(find.text(AppStrings.battleLeave), findsOneWidget);
      expect(tester.takeException(), isNull, reason: boss.label);
      expectSettled(game);
    }
  });

  testWidgets('số giây ước đoán khớp với lúc diễn thật', (tester) async {
    await enter(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    final app = ProviderScope.containerOf(
      tester.element(find.byType(Navigator)),
    );
    final map = app.read(campaignMapProvider);
    var estimated = 0.0;
    var played = 0.0;
    for (final chapter in const [3, 8, 14]) {
      final stage = map.chapterStages(Difficulty.normal, chapter)[6];
      final mission = app.read(campaignControllerProvider).missionFor(stage);
      navigator.popUntil((route) => route.isFirst);
      await tester.pumpAndSettle();
      unawaited(
        navigator.pushNamed(
          AppRoutes.battle,
          arguments: BattleMission(
            title: mission.title,
            ally: mission.enemy,
            enemy: mission.enemy,
            settle: (_) => const BattleOutcome(),
          ),
        ),
      );
      await waitForGame(tester);
      final game = gameOf(tester);
      var seconds = 0.0;
      while (find.text(AppStrings.battleLeave).evaluate().isEmpty) {
        await tester.pump(const Duration(milliseconds: 40));
        if (!game.isFilmPlaying.value) seconds += 0.04;
        expect(seconds, lessThan(120));
      }
      played += seconds;
      estimated += BattleDirector.secondsOf(game.report);
    }
    // Số ước đoán là thứ dùng để đo mọi ải, nên phải khớp với lúc diễn thật.
    expect(played / estimated, closeTo(1, 0.1));
  });

  testWidgets('vào trận đổi nhạc, ra trận về nhạc thành, tắt được', (
    tester,
  ) async {
    await enter(tester);
    expect(audio.music, MusicTrack.battle);
    tester
        .state<NavigatorState>(find.byType(Navigator))
        .popUntil((route) => route.isFirst);
    await tester.pumpAndSettle();
    expect(audio.music, MusicTrack.town);
    ProviderScope.containerOf(tester.element(find.byType(Navigator)))
        .read(settingsProvider.notifier)
        .toggle(GameSetting.music);
    await tester.pump();
    expect(audio.isMusicOn, isFalse);
  });
}
