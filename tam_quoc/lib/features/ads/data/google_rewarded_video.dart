import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../domain/services/rewarded_video.dart';

class GoogleRewardedVideo implements RewardedVideo {
  /// ID thử nghiệm công khai của Google. Chỉ đổi sang ID thật khi chủ dự án
  /// yêu cầu, và ID thật không được nằm trong mã nguồn.
  static final _unitId = Platform.isIOS
      ? 'ca-app-pub-3940256099942544/1712485313'
      : 'ca-app-pub-3940256099942544/5224354917';

  /// Mạng treo thì báo không có video thay vì để người chơi đợi mãi.
  static const _patience = Duration(seconds: 12);

  /// Video tải quá một giờ thì hết hạn; bỏ sớm hơn một chút.
  static const _shelfLife = Duration(minutes: 55);

  bool _hasStarted = false;
  Future<void>? _starting;
  Future<RewardedAd?>? _loading;
  DateTime _loadedAt = DateTime(0);

  @override
  bool needsPrivacyOptions = false;

  @override
  Future<void> prepare() async {
    try {
      await (_starting ??= _start().whenComplete(() => _starting = null));
      if (_hasStarted) unawaited(_load());
    } on Object catch (error) {
      debugPrint('Ads unavailable: $error');
    }
  }

  Future<void> _start() async {
    if (_hasStarted) return;
    await _askForConsent();
    if (!await ConsentInformation.instance.canRequestAds()) return;
    await MobileAds.instance.initialize().timeout(_patience);
    _hasStarted = true;
  }

  Future<void> _askForConsent() async {
    final updated = Completer<void>();
    void finish() {
      if (!updated.isCompleted) updated.complete();
    }

    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      finish,
      (error) {
        // Vẫn đi tiếp: lựa chọn từ lần trước có thể còn hiệu lực.
        debugPrint('Consent update failed: ${error.message}');
        finish();
      },
    );
    await updated.future.timeout(_patience, onTimeout: finish);
    final closed = Completer<void>();
    await ConsentForm.loadAndShowConsentFormIfRequired((error) {
      if (error != null) debugPrint('Consent form failed: ${error.message}');
      if (!closed.isCompleted) closed.complete();
    });
    // Không đặt giờ ở đây: người chơi có thể đang đọc bảng hỏi.
    await closed.future;
    await _refreshPrivacyOptions();
  }

  Future<void> _refreshPrivacyOptions() async => needsPrivacyOptions =
      await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
      PrivacyOptionsRequirementStatus.required;

  Future<RewardedAd?> _load() {
    final isStale = DateTime.now().difference(_loadedAt) > _shelfLife;
    if (_loading case final loading? when !isStale) return loading;
    _loadedAt = DateTime.now();
    final loaded = Completer<RewardedAd?>();
    unawaited(
      RewardedAd.load(
        adUnitId: _unitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: loaded.complete,
          onAdFailedToLoad: (error) {
            debugPrint('Video failed to load: ${error.code} ${error.message}');
            // Lần bấm sau sẽ tải lại từ đầu.
            _loading = null;
            loaded.complete(null);
          },
        ),
      ),
    );
    return _loading = loaded.future;
  }

  @override
  Future<VideoResult> show({required void Function() onEarned}) async {
    // Người chơi vừa bấm Xem nên không có bảng hỏi nào đang che; Google không
    // trả lời thì coi như chưa có video.
    await prepare().timeout(_patience, onTimeout: () {});
    if (!_hasStarted) return VideoResult.unavailable;
    final ad = await _load().timeout(_patience, onTimeout: () => null);
    if (ad == null) return VideoResult.unavailable;
    _loading = null;
    final result = await _present(ad, onEarned);
    unawaited(ad.dispose());
    unawaited(_load());
    return result;
  }

  Future<VideoResult> _present(RewardedAd ad, void Function() onEarned) async {
    final closed = Completer<VideoResult>();
    var hasEarned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (_) => closed.complete(
        hasEarned ? VideoResult.earned : VideoResult.dismissed,
      ),
      onAdFailedToShowFullScreenContent: (_, error) {
        debugPrint('Video failed to show: ${error.message}');
        closed.complete(VideoResult.unavailable);
      },
    );
    try {
      await ad.show(
        onUserEarnedReward: (_, _) {
          if (hasEarned) return;
          hasEarned = true;
          onEarned();
        },
      );
      return await closed.future;
    } on Object catch (error) {
      debugPrint('Video failed to show: $error');
      return VideoResult.unavailable;
    }
  }

  @override
  Future<void> showPrivacyOptions() async {
    try {
      final closed = Completer<void>();
      await ConsentForm.showPrivacyOptionsForm((error) {
        if (error != null) debugPrint('Privacy form: ${error.message}');
        if (!closed.isCompleted) closed.complete();
      });
      await closed.future;
      await _refreshPrivacyOptions();
    } on Object catch (error) {
      debugPrint('Privacy form failed: $error');
    }
  }
}
