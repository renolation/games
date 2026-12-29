import '../time/game_day.dart';
import '../utils/json_reader.dart';

/// Những việc người chơi làm mà nhiệm vụ có thể đếm. Tên enum được ghi vào
/// file lưu nên không đổi tên khi đã phát hành.
enum Activity {
  battle,
  defeat,
  stageCleared,
  heroLevel,
  recruit,
  idleClaim,
  tower,
  arena,
  enhance,
  shop,
  video,
  login,
  chest,
  forge,
  build,
  quest,
  dailyBoss,
  pass,
  codex,
  dispatch,
  puzzle,
}

/// Số lần đã làm từng việc: hôm nay, tuần này và từ trước tới giờ.
class ActivityLog {
  const ActivityLog({
    this.day = const GameDay(0),
    this.today = const {},
    this.thisWeek = const {},
    this.total = const {},
  });

  /// Ngày của các số đếm. Sang ngày mới thì số cũ coi như bằng 0.
  final GameDay day;
  final Map<Activity, int> today;
  final Map<Activity, int> thisWeek;
  final Map<Activity, int> total;

  /// Bản đã bỏ số của ngày và tuần cũ. Giờ máy chạy lùi thì giữ nguyên, để
  /// không làm lại được việc của hôm nay.
  ActivityLog at(GameDay now) => now.startsAfter(day)
      ? ActivityLog(
          day: now,
          thisWeek: now.week == day.week ? thisWeek : const {},
          total: total,
        )
      : this;

  ActivityLog add(Activity activity, int count, GameDay now) {
    final log = at(now);
    Map<Activity, int> plus(Map<Activity, int> counts) => {
      ...counts,
      activity: (counts[activity] ?? 0) + count,
    };
    return ActivityLog(
      day: log.day,
      today: plus(log.today),
      thisWeek: plus(log.thisWeek),
      total: plus(log.total),
    );
  }

  Map<String, Object?> toJson() => {
    'day': day.number,
    'today': _encode(today),
    'week': _encode(thisWeek),
    'total': _encode(total),
  };

  static ActivityLog fromJson(Map<String, Object?> json) => ActivityLog(
    day: GameDay(json.readInt('day')),
    today: _decode(json.readObject('today')),
    thisWeek: _decode(json.readObject('week')),
    total: _decode(json.readObject('total')),
  );

  static Map<String, Object?> _encode(Map<Activity, int> counts) => {
    for (final MapEntry(:key, :value) in counts.entries) key.name: value,
  };

  static Map<Activity, int> _decode(Map<String, Object?> json) {
    final counts = json.readCounts();
    return {
      for (final activity in Activity.values) activity: ?counts[activity.name],
    };
  }
}
