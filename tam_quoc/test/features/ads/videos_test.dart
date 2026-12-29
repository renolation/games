import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_routes.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/widgets/route_watcher.dart';
import 'package:tam_quoc/features/ads/ads_di.dart';
import 'package:tam_quoc/features/ads/domain/entities/video_offer.dart';
import 'package:tam_quoc/features/ads/domain/services/rewarded_video.dart';

import '../../support/fakes.dart';
import '../../support/town.dart';

void main() {
  late FakeVideo video;
  late FakeAudio audio;
  late List<Override> overrides;
  late DateTime now;

  setUpAll(loadGameFonts);

  setUp(() async {
    rootBundle.clear();
    video = FakeVideo();
    audio = FakeAudio();
    now = DateTime(2026, 5, 4, 8);
    overrides = [
      ...await testOverrides(video: video, audio: audio),
      clockProvider.overrideWithValue(() => now),
    ];
  });

  group('luật', () {
    late ProviderContainer game;

    setUp(() => game = ProviderContainer.test(overrides: overrides));

    int gold() => game.read(walletProvider)[GameResource.gold];
    Future<VideoResult> watch(VideoGift gift) async =>
        (await game.read(videoControllerProvider).watch(gift)).result;

    test('xem hết thì nhận quà, đủ lượt thì thôi, sang ngày có lại', () async {
      final before = gold();
      expect(await watch(VideoGift.gold), VideoResult.earned);
      expect(await watch(VideoGift.gold), VideoResult.earned);
      expect(gold(), before + 10000);
      expect(game.read(videosLeftProvider)[VideoGift.gold], 0);

      expect(await watch(VideoGift.gold), VideoResult.unavailable);
      expect(gold(), before + 10000);
      expect(video.shown, 2);

      now = now.add(const Duration(days: 1));
      game.invalidate(todayProvider);
      expect(game.read(videosLeftProvider)[VideoGift.gold], 2);
    });

    test('đóng sớm hoặc mất mạng thì không quà, không mất lượt', () async {
      final before = gold();
      for (final result in [VideoResult.dismissed, VideoResult.unavailable]) {
        video.next = result;
        expect(await watch(VideoGift.gold), result);
      }
      expect(gold(), before);
      expect(game.read(videosLeftProvider)[VideoGift.gold], 2);
    });

    test('nhạc tắt trong lúc xem rồi mở lại', () async {
      video.loading = Completer();
      final watching = watch(VideoGift.jade);
      expect(audio.isMusicOn, isFalse);
      video.loading!.complete();
      await watching;
      expect(audio.isMusicOn, isTrue);
    });

    test('quà treo máy chỉ có khi đã mở Treo Máy', () async {
      expect(game.read(videosLeftProvider), isNot(contains(VideoGift.idle)));
      clearStages(game, 5);
      final before = gold();
      expect(await watch(VideoGift.idle), VideoResult.earned);
      expect(gold(), greaterThan(before));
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
      final game = ProviderScope.containerOf(
        tester.element(find.byType(TamQuocApp)),
      );
      clearStages(game, 16);
      unawaited(
        tester
            .state<NavigatorState>(find.byType(Navigator))
            .pushNamed(AppRoutes.videos),
      );
      await tester.pumpAndSettle();
      return game;
    }

    for (final (name, size) in const [
      ('iPhone 17', Size(402, 874)),
      ('Android nhỏ', Size(360, 640)),
      ('iPad', Size(768, 1024)),
    ]) {
      testWidgets('không tràn trên $name, cả khi hết lượt', (tester) async {
        setScreen(tester, size);
        video.needsPrivacyOptions = true;
        await start(tester);
        for (final gift in [2, 1, 2, 2]) {
          for (var i = 0; i < gift; i++) {
            await tester.tap(find.text(AppStrings.see).first);
            await tester.pumpAndSettle();
            await tester.tap(find.text(AppStrings.done));
            await tester.pumpAndSettle();
          }
        }
        expect(find.text(AppStrings.noTurns), findsNWidgets(4));
        expect(find.text(AppStrings.videosLeft(0)), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('không có video thì báo, thử lại được', (tester) async {
      video.next = VideoResult.unavailable;
      await start(tester);
      await tester.tap(find.text(AppStrings.see).first);
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.videoFailed), findsOneWidget);
      video.next = VideoResult.earned;
      await tester.tap(find.text(AppStrings.tryAgain));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.rewards), findsOneWidget);
    });

    testWidgets('đang tải thì không bấm chồng, không thoát màn', (
      tester,
    ) async {
      video.loading = Completer();
      final game = await start(tester);
      await tester.tap(find.text(AppStrings.see).first);
      await tester.pump();
      expect(find.text(AppStrings.videoLoading), findsOneWidget);
      await tester.tap(find.text(AppStrings.see).first);
      await tester.tap(find.bySemanticsLabel(AppStrings.back));
      await tester.pump(const Duration(seconds: 1));
      expect(game.read(routeWatcherProvider).topName, AppRoutes.videos);
      video.loading!.complete();
      await tester.pumpAndSettle();
      expect(video.shown, 1);
      expect(find.text(AppStrings.rewards), findsOneWidget);
    });
  });
}
