abstract interface class AdHistoryRepository {
  /// Số ván đã hoàn tất tại lần hiện quảng cáo xen kẽ gần nhất, hoặc null.
  int? get lastInterstitialRun;

  void saveInterstitialRun(int completedRuns);
}
