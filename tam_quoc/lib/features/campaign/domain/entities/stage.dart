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
    this.vigor = 1,
  });

  static const perChapter = 15;
  static const chapterCount = 20;
  static const count = chapterCount * perChapter;

  /// Cứ chừng này ải trong chương thì có một tướng canh, tới trùm ở cuối.
  static const guardEvery = 5;

  final Difficulty difficulty;

  /// 1 tới [count], tính liền qua các chương.
  final int number;
  final String name;
  final List<StageEnemy> enemies;

  /// Thưởng lần đầu qua ải.
  final Reward reward;
  final String? bossId;

  /// Phần máu của cả đội địch so với chỉ số gốc.
  final double vigor;

  int get chapter => chapterOf(number);
  String get label => labelOf(number);
  bool get isBoss => bossId != null;

  /// Có tướng canh ải: mạnh hơn ải thường và rơi rương trang bị.
  static bool isGuarded(int number) =>
      number % guardEvery == 0 && number % perChapter != 0;

  /// Ải có quà lớn: hai ải canh, ải tiếp sức trước trùm, và trùm.
  static bool isRewarding(int number) =>
      number % guardEvery == 0 || number % perChapter == perChapter - 1;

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

  /// Các ải của một chương.
  List<Stage> chapterStages(Difficulty difficulty, int chapter) =>
      stages[difficulty]!.sublist(
        (chapter - 1) * Stage.perChapter,
        chapter * Stage.perChapter,
      );
}
