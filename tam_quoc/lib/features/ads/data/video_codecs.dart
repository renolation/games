import '../../../core/entities/bounty.dart';
import '../../../core/entities/daily_use.dart';
import '../../../core/storage/game_save.dart';
import '../domain/entities/video_offer.dart';

/// Số video đã xem hôm nay theo từng loại quà.
final videoSlice = SaveSlice<DailyUse>(
  'videos',
  decode: DailyUse.fromJson,
  encode: (use) => use.toJson(),
);

Map<VideoGift, VideoOffer> parseVideoOffers(Map<String, Object?> town) {
  final json = town['videos']! as Map<String, Object?>;
  VideoOffer offer(Map<String, Object?> json) =>
      (bounty: Bounty.fromJson(json), limit: json['limit']! as int);
  return {
    for (final gift in VideoGift.values)
      gift: offer(json[gift.name]! as Map<String, Object?>),
  };
}
