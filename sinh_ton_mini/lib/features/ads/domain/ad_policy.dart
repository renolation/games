/// Quyết định một quảng cáo toàn màn hình có được hiện hay không.
abstract final class AdPolicy {
  static const minCompletedRuns = 3;
  static const minRunsBetween = 2;
  static const minGap = Duration(seconds: 60);

  /// Quảng cáo mở app chỉ hiện khi quay lại sau khi rời app đủ lâu, đang ở menu
  /// (không trong trận), và đã cách quảng cáo toàn màn hình trước đủ lâu.
  static const minAppOpenAway = Duration(seconds: 30);
  static const minAppOpenGap = Duration(minutes: 3);

  /// Hiện khi rời màn kết quả.
  static bool canShowInterstitial({
    required int completedRuns,
    required int? lastInterstitialRun,
    required DateTime now,
    required DateTime? lastFullscreenAt,
    required bool usedRewardedAd,
  }) {
    if (usedRewardedAd || completedRuns < minCompletedRuns) return false;
    if (lastInterstitialRun != null &&
        completedRuns - lastInterstitialRun < minRunsBetween) {
      return false;
    }
    return lastFullscreenAt == null ||
        now.difference(lastFullscreenAt) >= minGap;
  }

  /// Hiện khi người chơi quay lại app.
  ///
  /// [onMenu] false nghĩa là đang trong trận. [awayFor] là thời gian vừa ở ngoài
  /// app. Lần mở app đầu tiên (không có lần rời trước) do nơi gọi chặn, nên ở
  /// đây chỉ xét lúc quay lại. Khoảng cách với quảng cáo toàn màn hình trước
  /// dùng chung [lastFullscreenAt] với quảng cáo xen kẽ, nên vừa xem quảng cáo
  /// xong quay lại thì không hiện.
  static bool canShowAppOpen({
    required bool onMenu,
    required Duration awayFor,
    required DateTime now,
    required DateTime? lastFullscreenAt,
  }) {
    if (!onMenu || awayFor < minAppOpenAway) return false;
    return lastFullscreenAt == null ||
        now.difference(lastFullscreenAt) >= minAppOpenGap;
  }
}
