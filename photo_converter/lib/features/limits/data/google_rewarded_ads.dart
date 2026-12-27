import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../domain/services/rewarded_ads.dart';
import 'ad_unit_ids.dart';

class GoogleRewardedAds implements RewardedAds {
  /// A loaded ad expires after an hour.
  static const _lifetime = Duration(minutes: 55);
  static const _loadLimit = Duration(seconds: 20);

  RewardedAd? _ad;
  DateTime _loadedAt = DateTime(0);
  Future<void>? _loading;
  bool _started = false;
  bool _consentUpdated = false;

  @override
  Future<void> prepare() {
    if (_ad != null && DateTime.now().difference(_loadedAt) < _lifetime) {
      return Future.value();
    }
    return _loading ??= _load().whenComplete(() => _loading = null);
  }

  Future<void> _load() async {
    try {
      await _ad?.dispose();
      _ad = null;
      if (!await _start()) return;
      final loaded = Completer<RewardedAd?>();
      await RewardedAd.load(
        adUnitId: AdUnitIds.rewarded,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            // Too late for the user who waited, but good for the next tap.
            if (loaded.isCompleted) {
              _keep(ad);
            } else {
              loaded.complete(ad);
            }
          },
          onAdFailedToLoad: (error) {
            debugPrint('Rewarded ad not loaded: ${error.message}');
            if (!loaded.isCompleted) loaded.complete(null);
          },
        ),
      );
      final ad = await loaded.future.timeout(_loadLimit, onTimeout: () => null);
      if (!loaded.isCompleted) loaded.complete(null);
      if (ad != null) _keep(ad);
    } on Exception catch (e) {
      debugPrint('Ads unavailable: $e');
    }
  }

  void _keep(RewardedAd ad) {
    if (_ad != null) unawaited(_ad!.dispose());
    _ad = ad;
    _loadedAt = DateTime.now();
  }

  /// Asks for consent where the law wants it, before anything else.
  Future<bool> _start() async {
    if (!_started) {
      if (await _updateConsent()) await _askForConsent();
      if (!await ConsentInformation.instance.canRequestAds()) return false;
      await MobileAds.instance.initialize();
      _started = true;
    }
    return ConsentInformation.instance.canRequestAds();
  }

  /// Has to happen once each time the app runs.
  Future<bool> _updateConsent() async {
    if (_consentUpdated) return true;
    final updated = Completer<bool>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () => updated.complete(true),
      (error) {
        // Consent from an earlier time may still count.
        debugPrint('Consent not updated: ${error.message}');
        updated.complete(false);
      },
    );
    return _consentUpdated = await updated.future;
  }

  Future<void> _askForConsent() async {
    final closed = Completer<void>();
    await ConsentForm.loadAndShowConsentFormIfRequired((error) {
      if (error != null) debugPrint('Consent form: ${error.message}');
      if (!closed.isCompleted) closed.complete();
    });
    await closed.future;
  }

  @override
  Future<AdOutcome> show() async {
    await prepare();
    final ad = _ad;
    _ad = null;
    if (ad == null) return AdOutcome.unavailable;
    var rewarded = false;
    final closed = Completer<AdOutcome>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        unawaited(ad.dispose());
        closed.complete(rewarded ? AdOutcome.rewarded : AdOutcome.closedEarly);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('Rewarded ad not shown: ${error.message}');
        unawaited(ad.dispose());
        closed.complete(AdOutcome.unavailable);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => rewarded = true);
    final outcome = await closed.future;
    // Loading ahead is not showing: the next ad still needs a tap.
    unawaited(prepare());
    return outcome;
  }

  @override
  Future<bool> needsPrivacyOptions() async {
    if (!await _updateConsent()) return false;
    final status = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    return status == PrivacyOptionsRequirementStatus.required;
  }

  @override
  Future<void> showPrivacyOptions() =>
      ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('Privacy options: ${error.message}');
      });
}
