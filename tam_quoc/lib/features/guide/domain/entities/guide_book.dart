import '../../../tutorial/domain/entities/tutorial_script.dart';

/// Nơi một mục dẫn tới. Tên được dùng trong `guide.json`.
enum GuidePlace {
  campaign,
  heroes,
  camp,
  recruit,
  formation,
  quests,
  tower,
  dailyBoss,
  pass,
  codex,
  dispatch,
  puzzles,
  arena,
  backup,
  store,
}

class GuideTopic {
  const GuideTopic({
    required this.id,
    required this.title,
    required this.text,
    this.place,
    this.unlockStage = 0,
    this.steps = const [],
  });

  final String id;
  final String title;
  final String text;
  final GuidePlace? place;

  /// Số ải Thường phải qua mới dùng được; vẫn đọc được trước đó.
  final int unlockStage;

  /// Các bước ngón tay chỉ trên màn thật.
  final List<TutorialStep> steps;
}

class GuideGroup {
  const GuideGroup(this.title, this.topics);

  final String title;
  final List<GuideTopic> topics;
}
