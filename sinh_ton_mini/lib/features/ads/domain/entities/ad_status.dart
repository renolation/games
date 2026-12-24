class AdStatus {
  const AdStatus({
    this.canRequestAds = false,
    this.rewardedReady = false,
    this.rewardedLoading = false,
    this.isShowing = false,
    this.privacyOptionsRequired = false,
  });

  /// Đã xong bước xin đồng ý và SDK cho phép tải quảng cáo.
  final bool canRequestAds;
  final bool rewardedReady;

  /// Đang tải video kế tiếp và chưa gặp lỗi. Sau một lần lỗi thì service tự
  /// thử lại ngầm, không tính là đang tải.
  final bool rewardedLoading;

  /// Có quảng cáo hoặc bảng xin đồng ý đang che màn hình.
  final bool isShowing;

  /// Luật ở khu vực này yêu cầu luôn có nút mở lại lựa chọn đồng ý.
  final bool privacyOptionsRequired;

  AdStatus copyWith({
    bool? canRequestAds,
    bool? rewardedReady,
    bool? rewardedLoading,
    bool? isShowing,
    bool? privacyOptionsRequired,
  }) => AdStatus(
    canRequestAds: canRequestAds ?? this.canRequestAds,
    rewardedReady: rewardedReady ?? this.rewardedReady,
    rewardedLoading: rewardedLoading ?? this.rewardedLoading,
    isShowing: isShowing ?? this.isShowing,
    privacyOptionsRequired:
        privacyOptionsRequired ?? this.privacyOptionsRequired,
  );

  Object get _values => (
    canRequestAds,
    rewardedReady,
    rewardedLoading,
    isShowing,
    privacyOptionsRequired,
  );

  @override
  bool operator ==(Object other) =>
      other is AdStatus && other._values == _values;

  @override
  int get hashCode => _values.hashCode;
}
