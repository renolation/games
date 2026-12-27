enum AdOutcome {
  /// The ad network confirmed the reward.
  rewarded,

  /// The user closed the ad before the reward.
  closedEarly,
  unavailable,
}

abstract interface class RewardedAds {
  /// Gets an ad ready, so that [show] can start at once.
  Future<void> prepare();
  Future<AdOutcome> show();

  /// Whether the user must be able to change the ad consent again.
  Future<bool> needsPrivacyOptions();
  Future<void> showPrivacyOptions();
}
