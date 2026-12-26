import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/ads/domain/ad_policy.dart';

void main() {
  final now = DateTime(2026, 1, 1, 12);

  bool allowed({
    int completedRuns = 10,
    int? lastInterstitialRun,
    Duration? sinceLast,
    bool usedRewardedAd = false,
  }) => AdPolicy.canShowInterstitial(
    completedRuns: completedRuns,
    lastInterstitialRun: lastInterstitialRun,
    now: now,
    lastFullscreenAt: sinceLast == null ? null : now.subtract(sinceLast),
    usedRewardedAd: usedRewardedAd,
  );

  test('skips the first two runs', () {
    expect(allowed(completedRuns: 0), isFalse);
    expect(allowed(completedRuns: 2), isFalse);
    expect(allowed(completedRuns: 3), isTrue);
  });

  test('needs two runs since the last interstitial', () {
    expect(allowed(lastInterstitialRun: 10), isFalse);
    expect(allowed(lastInterstitialRun: 9), isFalse);
    expect(allowed(lastInterstitialRun: 8), isTrue);
  });

  test('needs sixty seconds since any fullscreen ad', () {
    expect(allowed(sinceLast: const Duration(milliseconds: 59999)), isFalse);
    expect(allowed(sinceLast: const Duration(seconds: 60)), isTrue);
  });

  test('never follows a run that used a rewarded ad', () {
    expect(allowed(usedRewardedAd: true), isFalse);
  });

  group('app open', () {
    bool canOpen({
      bool onMenu = true,
      Duration awayFor = const Duration(seconds: 30),
      Duration? sinceFullscreen,
    }) => AdPolicy.canShowAppOpen(
      onMenu: onMenu,
      awayFor: awayFor,
      now: now,
      lastFullscreenAt: sinceFullscreen == null
          ? null
          : now.subtract(sinceFullscreen),
    );

    test('never shows during a match', () {
      expect(canOpen(onMenu: false), isFalse);
    });

    test('needs at least thirty seconds away', () {
      expect(canOpen(awayFor: const Duration(milliseconds: 29999)), isFalse);
      expect(canOpen(awayFor: const Duration(seconds: 30)), isTrue);
    });

    test('needs three minutes since any fullscreen ad', () {
      expect(canOpen(sinceFullscreen: const Duration(seconds: 179)), isFalse);
      expect(canOpen(sinceFullscreen: const Duration(minutes: 3)), isTrue);
    });

    test('shows on the menu when never showed a fullscreen ad', () {
      expect(canOpen(), isTrue);
    });
  });
}
