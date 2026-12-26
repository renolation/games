import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../domain/entities/ad_status.dart';
import '../../domain/services/ad_service.dart';
import '../ad_unit_ids.dart';

class GoogleAdService implements AdService {
  static const _maxRetryDelay = Duration(seconds: 64);

  final _changes = StreamController<AdStatus>.broadcast(sync: true);
  AdStatus _status = const AdStatus();
  Future<void>? _starting;
  late AdUnitIds _unitIds;
  bool _isDisposed = false;

  RewardedAd? _rewarded;
  InterstitialAd? _interstitial;
  AppOpenAd? _appOpen;
  Timer? _rewardedRetry;
  Timer? _interstitialRetry;
  Timer? _appOpenRetry;
  int _rewardedFailures = 0;
  int _interstitialFailures = 0;
  int _appOpenFailures = 0;

  @override
  AdStatus get status => _status;

  @override
  Stream<AdStatus> get changes => _changes.stream;

  @override
  Future<void> start() {
    if (_status.canRequestAds) return Future.value();
    return _starting ??= _start().whenComplete(() => _starting = null);
  }

  Future<void> _start() async {
    try {
      _unitIds = await AdUnitIds.load();
      await _askForConsent();
      if (!await ConsentInformation.instance.canRequestAds()) return;
      await MobileAds.instance.initialize();
      if (_isDisposed) return;
      _update(_status.copyWith(canRequestAds: true, rewardedLoading: true));
      _loadRewarded();
      _loadInterstitial();
      _loadAppOpen();
    } on Object catch (error) {
      debugPrint('Ads unavailable: $error');
    }
  }

  Future<void> _askForConsent() async {
    final updated = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      updated.complete,
      (error) {
        // Vẫn đi tiếp: đồng ý từ phiên trước có thể còn hiệu lực.
        debugPrint('Consent update failed: ${error.message}');
        updated.complete();
      },
    );
    await updated.future;
    if (await ConsentInformation.instance.getConsentStatus() ==
        ConsentStatus.required) {
      await _showConsentForm();
    }
    await _refreshPrivacyRequirement();
  }

  /// Tải và hiện thành hai bước để biết lúc nào bảng che màn hình: mạng chậm
  /// thì nó có thể hiện ra giữa trận, và game phải dừng như khi có quảng cáo.
  Future<void> _showConsentForm() async {
    final loaded = Completer<ConsentForm?>();
    ConsentForm.loadConsentForm(loaded.complete, (error) {
      debugPrint('Consent form failed to load: ${error.message}');
      loaded.complete(null);
    });
    final form = await loaded.future;
    if (form == null || _isDisposed) return;
    final dismissed = Completer<void>();
    _update(_status.copyWith(isShowing: true));
    try {
      form.show((error) {
        if (error != null) debugPrint('Consent form failed: ${error.message}');
        dismissed.complete();
      });
      await dismissed.future;
    } finally {
      _update(_status.copyWith(isShowing: false));
    }
  }

  Future<void> _refreshPrivacyRequirement() async {
    final requirement = await ConsentInformation.instance
        .getPrivacyOptionsRequirementStatus();
    _update(
      _status.copyWith(
        privacyOptionsRequired:
            requirement == PrivacyOptionsRequirementStatus.required,
      ),
    );
  }

  @override
  Future<void> showPrivacyOptions() async {
    try {
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('Privacy form: ${error.message}');
      });
      await _refreshPrivacyRequirement();
    } on Object catch (error) {
      debugPrint('Privacy form failed: $error');
    }
  }

  void _loadRewarded() {
    unawaited(
      RewardedAd.load(
        adUnitId: _unitIds.rewarded,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            if (_isDisposed) return unawaited(ad.dispose());
            _rewardedFailures = 0;
            _rewarded = ad;
            _update(
              _status.copyWith(rewardedReady: true, rewardedLoading: false),
            );
          },
          onAdFailedToLoad: (error) {
            debugPrint(
              'Rewarded ad failed to load: ${error.code} ${error.message}',
            );
            if (_isDisposed) return;
            _update(_status.copyWith(rewardedLoading: false));
            _rewardedRetry = Timer(
              _retryDelay(_rewardedFailures++),
              _loadRewarded,
            );
          },
        ),
      ),
    );
  }

  void _loadInterstitial() {
    unawaited(
      InterstitialAd.load(
        adUnitId: _unitIds.interstitial,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            if (_isDisposed) return unawaited(ad.dispose());
            _interstitialFailures = 0;
            _interstitial = ad;
          },
          onAdFailedToLoad: (error) {
            debugPrint(
              'Interstitial ad failed to load: ${error.code} ${error.message}',
            );
            if (_isDisposed) return;
            _interstitialRetry = Timer(
              _retryDelay(_interstitialFailures++),
              _loadInterstitial,
            );
          },
        ),
      ),
    );
  }

  void _loadAppOpen() {
    unawaited(
      AppOpenAd.load(
        adUnitId: _unitIds.appOpen,
        request: const AdRequest(),
        adLoadCallback: AppOpenAdLoadCallback(
          onAdLoaded: (ad) {
            if (_isDisposed) return unawaited(ad.dispose());
            _appOpenFailures = 0;
            _appOpen = ad;
            _update(_status.copyWith(appOpenReady: true));
          },
          onAdFailedToLoad: (error) {
            debugPrint(
              'App open ad failed to load: ${error.code} ${error.message}',
            );
            if (_isDisposed) return;
            _appOpenRetry = Timer(
              _retryDelay(_appOpenFailures++),
              _loadAppOpen,
            );
          },
        ),
      ),
    );
  }

  /// 2, 4, 8... giây, tối đa [_maxRetryDelay].
  Duration _retryDelay(int failures) =>
      Duration(seconds: min(_maxRetryDelay.inSeconds, 2 << min(failures, 5)));

  @override
  Future<bool> showRewarded({required void Function() onEarned}) async {
    final ad = _rewarded;
    if (ad == null) return false;
    _rewarded = null;
    _update(_status.copyWith(rewardedReady: false, rewardedLoading: true));
    final shown = await _present<RewardedAd>(
      ad,
      attach: (callback) => ad.fullScreenContentCallback = callback,
      show: () => ad.show(onUserEarnedReward: (_, _) => onEarned()),
    );
    if (!_isDisposed) _loadRewarded();
    return shown;
  }

  @override
  Future<bool> showInterstitial() async {
    final ad = _interstitial;
    if (ad == null) return false;
    _interstitial = null;
    final shown = await _present<InterstitialAd>(
      ad,
      attach: (callback) => ad.fullScreenContentCallback = callback,
      show: ad.show,
    );
    if (!_isDisposed) _loadInterstitial();
    return shown;
  }

  @override
  Future<bool> showAppOpen() async {
    final ad = _appOpen;
    if (ad == null) return false;
    _appOpen = null;
    _update(_status.copyWith(appOpenReady: false));
    final shown = await _present<AppOpenAd>(
      ad,
      attach: (callback) => ad.fullScreenContentCallback = callback,
      show: ad.show,
    );
    if (!_isDisposed) _loadAppOpen();
    return shown;
  }

  /// Hiện quảng cáo, chờ tới khi đóng hoặc lỗi, rồi giải phóng nó.
  Future<bool> _present<T extends Ad>(
    T ad, {
    required void Function(FullScreenContentCallback<T>) attach,
    required Future<void> Function() show,
  }) async {
    final closed = Completer<bool>();
    void close({required bool shown}) {
      if (!closed.isCompleted) closed.complete(shown);
    }

    attach(
      FullScreenContentCallback<T>(
        onAdDismissedFullScreenContent: (_) => close(shown: true),
        onAdFailedToShowFullScreenContent: (_, error) {
          debugPrint('Ad failed to show: ${error.message}');
          close(shown: false);
        },
      ),
    );
    _update(_status.copyWith(isShowing: true));
    try {
      await show();
      return await closed.future;
    } on Object catch (error) {
      debugPrint('Ad failed to show: $error');
      return false;
    } finally {
      _update(_status.copyWith(isShowing: false));
      unawaited(ad.dispose());
    }
  }

  void _update(AdStatus next) {
    if (_isDisposed || next == _status) return;
    _status = next;
    _changes.add(next);
  }

  void dispose() {
    _isDisposed = true;
    _rewardedRetry?.cancel();
    _interstitialRetry?.cancel();
    _appOpenRetry?.cancel();
    unawaited(_rewarded?.dispose());
    unawaited(_interstitial?.dispose());
    unawaited(_appOpen?.dispose());
    unawaited(_changes.close());
  }
}
