class AdStatus {
  const AdStatus({
    this.canRequestAds = false,
    this.rewardedReady = false,
    this.isShowing = false,
    this.privacyOptionsRequired = false,
  });

  /// Đã xong bước xin đồng ý và SDK cho phép tải quảng cáo.
  final bool canRequestAds;
  final bool rewardedReady;

  /// Có quảng cáo đang che toàn màn hình.
  final bool isShowing;

  /// Luật ở khu vực này yêu cầu luôn có nút mở lại lựa chọn đồng ý.
  final bool privacyOptionsRequired;

  AdStatus copyWith({
    bool? canRequestAds,
    bool? rewardedReady,
    bool? isShowing,
    bool? privacyOptionsRequired,
  }) => AdStatus(
    canRequestAds: canRequestAds ?? this.canRequestAds,
    rewardedReady: rewardedReady ?? this.rewardedReady,
    isShowing: isShowing ?? this.isShowing,
    privacyOptionsRequired:
        privacyOptionsRequired ?? this.privacyOptionsRequired,
  );

  Object get _values =>
      (canRequestAds, rewardedReady, isShowing, privacyOptionsRequired);

  @override
  bool operator ==(Object other) =>
      other is AdStatus && other._values == _values;

  @override
  int get hashCode => _values.hashCode;
}
