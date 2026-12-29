import '../utils/json_reader.dart';
import 'reward.dart';

/// Quà gồm phần cố định và phần tính bằng số phút treo máy, để quà hằng ngày
/// lớn dần theo người chơi mà không phải viết bảng riêng.
class Bounty {
  const Bounty({this.fixed = Reward.none, this.idleMinutes = 0});

  final Reward fixed;
  final int idleMinutes;

  static Bounty fromJson(Map<String, Object?> json) => Bounty(
    fixed: Reward.fromJson(json),
    idleMinutes: json.readInt('minutes'),
  );
}
