import 'ad_policy.dart';
import 'repositories/ad_history_repository.dart';
import 'services/ad_service.dart';

/// Điểm gọi quảng cáo của các màn hình: áp dụng [AdPolicy] và ghi nhớ lần hiện
/// gần nhất.
class AdCoordinator {
  AdCoordinator({
    required this._service,
    required this._history,
    required this._now,
  });

  final AdService _service;
  final AdHistoryRepository _history;
  final DateTime Function() _now;
  DateTime? _lastFullscreenAt;

  /// Gọi [onEarned] nhiều nhất một lần, kể cả khi SDK báo thưởng lặp lại.
  Future<void> showRewarded({required void Function() onEarned}) async {
    if (!_service.status.rewardedReady || _service.status.isShowing) return;
    var earned = false;
    final shown = await _service.showRewarded(
      onEarned: () {
        if (earned) return;
        earned = true;
        onEarned();
      },
    );
    if (shown) _lastFullscreenAt = _now();
  }

  /// Hiện quảng cáo xen kẽ nếu được phép; hoàn tất khi có thể đi tiếp.
  Future<void> maybeShowInterstitial({
    required int completedRuns,
    required bool usedRewardedAd,
  }) async {
    final allowed = AdPolicy.canShowInterstitial(
      completedRuns: completedRuns,
      lastInterstitialRun: _history.lastInterstitialRun,
      now: _now(),
      lastFullscreenAt: _lastFullscreenAt,
      usedRewardedAd: usedRewardedAd,
    );
    if (!allowed || !await _service.showInterstitial()) return;
    _lastFullscreenAt = _now();
    _history.saveInterstitialRun(completedRuns);
  }

  /// Hiện quảng cáo mở app khi người chơi quay lại, nếu được phép.
  ///
  /// [onMenu] false nghĩa là đang trong trận. [awayFor] là thời gian vừa ở ngoài
  /// app. Nơi gọi chỉ gọi khi thật sự có một lần rời app trước đó (bỏ qua lần mở
  /// đầu tiên và lần quay lại ngay sau một quảng cáo).
  Future<void> maybeShowAppOpen({
    required bool onMenu,
    required Duration awayFor,
  }) async {
    final allowed = AdPolicy.canShowAppOpen(
      onMenu: onMenu,
      awayFor: awayFor,
      now: _now(),
      lastFullscreenAt: _lastFullscreenAt,
    );
    if (!allowed || _service.status.isShowing) return;
    if (!await _service.showAppOpen()) return;
    _lastFullscreenAt = _now();
  }
}
