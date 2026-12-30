import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/game_feature.dart';
import '../../core/entities/reward.dart';
import '../../core/settings/game_settings.dart';
import '../campaign/campaign_di.dart';
import '../inventory/inventory_di.dart';
import 'data/google_rewarded_video.dart';
import 'data/video_codecs.dart' as codecs;
import 'domain/entities/video_offer.dart';
import 'domain/services/rewarded_video.dart';

final rewardedVideoProvider = Provider<RewardedVideo>(
  (ref) => GoogleRewardedVideo(),
);

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final videoOffersProvider = Provider<Map<VideoGift, VideoOffer>>(
  (ref) => throw StateError('videoOffersProvider must be overridden'),
);

/// Số lượt còn lại hôm nay của các quà đã mở.
final videosLeftProvider = Provider<Map<VideoGift, int>>((ref) {
  final use = ref
      .watch(gameSaveProvider.select((save) => save.read(codecs.videoSlice)))
      .at(ref.watch(todayProvider));
  final hasIdle = ref.watch(featureOpenProvider(GameFeature.idle));
  return {
    for (final MapEntry(key: gift, value: offer)
        in ref.watch(videoOffersProvider).entries)
      if (gift != VideoGift.idle || hasIdle)
        gift: (offer.limit - use.of(gift.name)).clamp(0, offer.limit),
  };
});

/// Nhận quà video mà không cần xem. App nối với Thẻ Trọn Đời.
final skipsVideoProvider = Provider<bool>((ref) => false);

final videoControllerProvider = Provider<VideoController>(VideoController.new);

class VideoController {
  VideoController(this._ref);

  final Ref _ref;

  /// Xem video để lấy [gift]. Chỉ trừ lượt khi đã xem đủ; `reward` khác null
  /// khi và chỉ khi quà đã vào túi.
  Future<({VideoResult result, Reward? reward})> watch(VideoGift gift) async {
    if ((_ref.read(videosLeftProvider)[gift] ?? 0) == 0) {
      return (result: VideoResult.unavailable, reward: null);
    }
    if (_ref.read(skipsVideoProvider)) {
      return (result: VideoResult.earned, reward: _give(gift));
    }
    final audio = _ref.read(gameAudioProvider);
    Reward? reward;
    // Nhạc của game không chồng lên tiếng của video.
    audio.setMusicEnabled(enabled: false);
    try {
      final result = await _ref
          .read(rewardedVideoProvider)
          .show(onEarned: () => reward = _give(gift));
      return (result: result, reward: reward);
    } finally {
      audio.setMusicEnabled(
        enabled: _ref.read(settingsProvider).contains(GameSetting.music),
      );
    }
  }

  Reward _give(VideoGift gift) {
    final offer = _ref.read(videoOffersProvider)[gift]!;
    final reward = _ref.read(bountyRewardProvider)(offer.bounty);
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      draft.update(
        codecs.videoSlice,
        (use) => use.add(gift.name, _ref.read(todayProvider)),
      );
      _ref.read(activityTrackerProvider)(draft, Activity.video);
      _ref.read(rewardGranterProvider).grant(draft, reward);
    });
    return reward;
  }
}
