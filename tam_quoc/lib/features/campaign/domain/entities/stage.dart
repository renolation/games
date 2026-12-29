import '../../../../core/entities/difficulty.dart';
import '../../../../core/entities/reward.dart';

export '../../../../core/entities/difficulty.dart';

typedef StageEnemy = ({String heroId, int slot, int level, double scale});

/// Một ải ở một độ khó.
class Stage {
  const Stage({
    required this.difficulty,
    required this.number,
    required this.name,
    required this.enemies,
    required this.reward,
    this.bossId,
  });

  static const perChapter = 10;
  static const count = 100;

  final Difficulty difficulty;

  /// 1-100, tính liền qua các chương.
  final int number;
  final String name;
  final List<StageEnemy> enemies;

  /// Thưởng lần đầu qua ải.
  final Reward reward;
  final String? bossId;

  int get chapter => chapterOf(number);
  String get label => labelOf(number);
  bool get isBoss => bossId != null;

  static int chapterOf(int number) => (number - 1) ~/ perChapter + 1;
  static String labelOf(int number) =>
      '${chapterOf(number)}-${(number - 1) % perChapter + 1}';
}

/// Toàn bộ bản đồ: tên chương và các ải theo độ khó.
class CampaignMap {
  const CampaignMap({required this.chapters, required this.stages});

  final List<String> chapters;
  final Map<Difficulty, List<Stage>> stages;

  Stage stage(Difficulty difficulty, int number) =>
      stages[difficulty]![number - 1];

  /// Mười ải của một chương.
  List<Stage> chapterStages(Difficulty difficulty, int chapter) =>
      stages[difficulty]!.sublist(
        (chapter - 1) * Stage.perChapter,
        chapter * Stage.perChapter,
      );
}
