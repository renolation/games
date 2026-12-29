import '../time/game_day.dart';
import '../utils/json_reader.dart';

/// Mọi lượt đặt lại lúc 0 giờ, gom một chỗ để không lượt nào bị bỏ sót: lượt
/// leo tháp, món đã mua, quà đã nhận hôm nay.
class DailyUse {
  const DailyUse({this.day = const GameDay(0), this.counts = const {}});

  final GameDay day;
  final Map<String, int> counts;

  DailyUse at(GameDay today) =>
      today.startsAfter(day) ? DailyUse(day: today) : this;

  int of(String key) => counts[key] ?? 0;
  bool has(String key) => of(key) > 0;

  DailyUse add(String key, GameDay today, [int count = 1]) {
    final now = at(today);
    return DailyUse(
      day: now.day,
      counts: {...now.counts, key: now.of(key) + count},
    );
  }

  Map<String, Object?> toJson() => {'day': day.number, 'counts': counts};

  static DailyUse fromJson(Map<String, Object?> json) => DailyUse(
    day: GameDay(json.readInt('day')),
    counts: json.readObject('counts').readCounts(),
  );
}
