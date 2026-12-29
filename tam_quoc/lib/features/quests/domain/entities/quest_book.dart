import '../../../../core/entities/activity.dart';
import '../../../../core/entities/bounty.dart';
import '../../../../core/entities/game_feature.dart';
import '../../../../core/entities/reward.dart';

enum QuestPeriod { daily, weekly }

/// Một việc lặp lại mỗi ngày hoặc mỗi tuần, làm xong thì được điểm.
class QuestTask {
  const QuestTask({
    required this.activity,
    required this.need,
    required this.points,
    this.feature,
  });

  final Activity activity;
  final int need;
  final int points;

  /// Tính năng phải mở trước mới làm được.
  final GameFeature? feature;

  /// Mỗi bảng chỉ có một việc cho mỗi loại, nên tên việc là khóa.
  String get key => activity.name;
}

enum GoalKind {
  stage,
  gear,
  breakthrough,
  heroes,
  tower,
  hall,
  barracks,
  forge,
}

/// Một mục tiêu của chương cốt truyện, đo bằng thứ người chơi đang có.
class StoryGoal {
  const StoryGoal(this.kind, this.need);

  final GoalKind kind;
  final int need;

  String get key => '${kind.name}.$need';
}

/// Toàn bộ nhiệm vụ. Bảng nào cũng cộng đủ 100 điểm, có rương ở mỗi 20 điểm.
class QuestBook {
  const QuestBook({
    required this.tasks,
    required this.chests,
    required this.chapters,
    required this.storyChests,
    required this.goalReward,
  });

  static const chestStep = 20;

  final Map<QuestPeriod, List<QuestTask>> tasks;
  final Map<QuestPeriod, List<Bounty>> chests;
  final List<List<StoryGoal>> chapters;
  final List<Bounty> storyChests;
  final Reward goalReward;

  static int pointsAt(int chest) => (chest + 1) * chestStep;
}

/// Phần phải nhớ lâu hơn một ngày. Phần trong ngày nằm ở `DailyUse`.
class QuestLog {
  const QuestLog({
    this.week = 0,
    this.weekClaims = const {},
    this.chapter = 0,
    this.storyClaims = const {},
  });

  final int week;
  final Set<String> weekClaims;

  /// Chương đang làm, đếm từ 0; bằng số chương là đã xong hết.
  final int chapter;
  final Set<String> storyClaims;

  /// Bỏ phần đã nhận của tuần cũ. Lùi giờ một tuần thì giữ nguyên, để không
  /// nhận lại; tuần đã ghi nằm xa trong tương lai là do giờ máy từng sai.
  QuestLog at(int week) => week > this.week || this.week - week > 1
      ? QuestLog(week: week, chapter: chapter, storyClaims: storyClaims)
      : this;

  QuestLog claimWeekly(String key) => QuestLog(
    week: week,
    weekClaims: {...weekClaims, key},
    chapter: chapter,
    storyClaims: storyClaims,
  );

  /// Nhận đủ [total] thứ của chương thì sang chương kế.
  QuestLog claimStory(String key, {required int total}) {
    final claims = {...storyClaims, key};
    final isDone = claims.length >= total;
    return QuestLog(
      week: week,
      weekClaims: weekClaims,
      chapter: isDone ? chapter + 1 : chapter,
      storyClaims: isDone ? const {} : claims,
    );
  }
}
