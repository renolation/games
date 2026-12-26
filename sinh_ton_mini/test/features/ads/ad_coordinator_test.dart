import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sinh_ton_mini/core/storage/key_value_store.dart';
import 'package:sinh_ton_mini/features/ads/data/repositories/stored_ad_history_repository.dart';
import 'package:sinh_ton_mini/features/ads/domain/ad_coordinator.dart';

import '../../support/fakes.dart';

class _MockStore extends Mock implements KeyValueStore {}

void main() {
  late FakeAdService ads;
  late StoredAdHistoryRepository history;
  late DateTime now;
  late AdCoordinator coordinator;

  setUp(() {
    ads = FakeAdService();
    history = StoredAdHistoryRepository(MemoryStore());
    now = DateTime(2026);
    coordinator = AdCoordinator(service: ads, history: history, now: () => now);
  });

  Future<void> leave(int completedRuns) => coordinator.maybeShowInterstitial(
    completedRuns: completedRuns,
    usedRewardedAd: false,
  );

  test('a reward is granted once even if the SDK reports it twice', () async {
    var rewards = 0;
    final done = coordinator.showRewarded(onEarned: () => rewards++);
    ads
      ..earn()
      ..earn()
      ..close();
    await done;
    expect(rewards, 1);
  });

  test('closing early grants nothing', () async {
    var rewards = 0;
    final done = coordinator.showRewarded(onEarned: () => rewards++);
    ads.close();
    await done;
    expect(rewards, 0);
  });

  test('a second tap while an ad is open is ignored', () async {
    final done = coordinator.showRewarded(onEarned: () {});
    await coordinator.showRewarded(onEarned: () {});
    expect(ads.rewardedShown, 1);
    ads.close();
    await done;
  });

  test('the gap is measured from when the last ad closed', () async {
    final rewarded = coordinator.showRewarded(onEarned: () {});
    now = now.add(const Duration(seconds: 30));
    ads.close();
    await rewarded;

    now = now.add(const Duration(seconds: 59));
    await leave(5);
    expect(ads.interstitialsShown, 0);

    now = now.add(const Duration(seconds: 1));
    final shown = leave(5);
    ads.close();
    await shown;
    expect(ads.interstitialsShown, 1);
    expect(history.lastInterstitialRun, 5);
  });

  test('an interstitial that failed to show does not count', () async {
    final failed = leave(3);
    ads.close(shown: false);
    await failed;
    expect(history.lastInterstitialRun, isNull);
  });

  test('moves on at once when no interstitial is ready', () async {
    ads = FakeAdService(ready: false);
    coordinator = AdCoordinator(service: ads, history: history, now: () => now);
    await leave(3);
    expect(history.lastInterstitialRun, isNull);
  });

  test('unreadable history counts as never shown', () {
    final store = _MockStore();
    when(() => store.read(any())).thenReturn('oops');
    expect(StoredAdHistoryRepository(store).lastInterstitialRun, isNull);
  });

  group('app open', () {
    Future<void> resume({
      bool onMenu = true,
      Duration awayFor = const Duration(seconds: 30),
    }) => coordinator.maybeShowAppOpen(onMenu: onMenu, awayFor: awayFor);

    test('shows on the menu after a long enough absence', () async {
      final shown = resume();
      ads.close();
      await shown;
      expect(ads.appOpensShown, 1);
    });

    test('does not show during a match', () async {
      await resume(onMenu: false);
      expect(ads.appOpensShown, 0);
    });

    test('does not show after a short absence', () async {
      await resume(awayFor: const Duration(seconds: 29));
      expect(ads.appOpensShown, 0);
    });

    test('does not show when none is ready', () async {
      ads = FakeAdService(ready: false);
      coordinator = AdCoordinator(
        service: ads,
        history: history,
        now: () => now,
      );
      await resume();
      expect(ads.appOpensShown, 0);
    });

    test(
      'shown app open blocks an interstitial within three minutes',
      () async {
        final opened = resume();
        ads.close();
        await opened;

        now = now.add(const Duration(seconds: 59));
        await leave(5);
        expect(ads.interstitialsShown, 0);
      },
    );

    test('an interstitial blocks an app open within three minutes', () async {
      final shown = leave(5);
      now = now.add(const Duration(seconds: 1));
      ads.close();
      await shown;
      expect(ads.interstitialsShown, 1);

      now = now.add(const Duration(minutes: 2));
      await resume();
      expect(ads.appOpensShown, 0);

      now = now.add(const Duration(minutes: 1));
      final opened = resume();
      ads.close();
      await opened;
      expect(ads.appOpensShown, 1);
    });
  });
}
