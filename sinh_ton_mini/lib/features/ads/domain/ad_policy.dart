/// Quyết định quảng cáo xen kẽ có được hiện khi rời màn kết quả hay không.
abstract final class AdPolicy {
  static const minCompletedRuns = 3;
  static const minRunsBetween = 2;
  static const minGap = Duration(seconds: 60);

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
}
