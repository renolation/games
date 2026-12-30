import 'stage.dart';

enum KeptUnlock { hard, nightmare }

/// Người chơi đã đi tới đâu. Ải phải qua lần lượt nên mỗi độ khó chỉ cần nhớ
/// số ải đã qua.
class CampaignProgress {
  const CampaignProgress({
    this.cleared = const {},
    this.difficulty = Difficulty.normal,
    this.idleSince,
    this.claimedMilestones = const {},
    this.keptUnlocks = const {},
    this.hasJustLost = false,
  });

  /// Chương ở mức Khó mở từ khi qua hết chương này của mức Thường; tương tự
  /// cho Ác Mộng với mức Khó.
  static const _unlockAt = {
    Difficulty.normal: 0,
    Difficulty.hard: 6 * Stage.perChapter,
    Difficulty.nightmare: 10 * Stage.perChapter,
  };

  /// Qua ải Thường này thì mở trần cấp tướng cao nhất để đội không
  /// phải đứng ở trần 100 khi địch đã tới gần cấp 100.
  static const highLevelStage = 10 * Stage.perChapter;

  final Map<Difficulty, int> cleared;

  /// Độ khó đang chọn trên bản đồ.
  final Difficulty difficulty;

  /// Lúc kho treo máy bắt đầu tích lại; null khi chưa mở.
  final DateTime? idleSince;

  /// Các mốc thưởng tiến độ đã nhận, theo số ải.
  final Set<int> claimedMilestones;

  /// Thứ đã mở từ trước khi điều kiện mở bị dời, giữ nguyên cho người chơi cũ.
  final Set<KeptUnlock> keptUnlocks;

  /// Vừa thua mà chưa qua thêm ải nào, để lời khuyên không tới muộn.
  final bool hasJustLost;

  int clearedIn(Difficulty difficulty) => cleared[difficulty] ?? 0;

  /// Số ải Thường đã qua, là thước đo để mở tính năng.
  int get normalCleared => clearedIn(Difficulty.normal);

  bool isDifficultyOpen(Difficulty difficulty) {
    final below = _below(difficulty);
    return below == null ||
        clearedIn(below) >= _unlockAt[difficulty]! ||
        keptUnlocks.contains(
          difficulty == Difficulty.hard
              ? KeptUnlock.hard
              : KeptUnlock.nightmare,
        );
  }

  bool get isHighLevelOpen => normalCleared >= highLevelStage;

  /// Ải ở mức dưới phải qua để mở [difficulty].
  static int unlockStage(Difficulty difficulty) => _unlockAt[difficulty]!;

  static Difficulty? belowOf(Difficulty difficulty) => _below(difficulty);

  bool isChapterOpen(Difficulty difficulty, int chapter) {
    if (clearedIn(difficulty) < (chapter - 1) * Stage.perChapter) return false;
    final below = _below(difficulty);
    return below == null ||
        (isDifficultyOpen(difficulty) &&
            clearedIn(below) >= chapter * Stage.perChapter);
  }

  /// Ải kế tiếp ở một độ khó; null khi đã hết hoặc chương kế còn khóa.
  int? nextStage(Difficulty difficulty) {
    final number = clearedIn(difficulty) + 1;
    if (number > Stage.count) return null;
    return isChapterOpen(difficulty, Stage.chapterOf(number)) ? number : null;
  }

  CampaignProgress clear(Stage stage) =>
      stage.number == clearedIn(stage.difficulty) + 1
      ? copyWith(
          cleared: {...cleared, stage.difficulty: stage.number},
          hasJustLost: false,
        )
      : this;

  CampaignProgress copyWith({
    Map<Difficulty, int>? cleared,
    Difficulty? difficulty,
    DateTime? idleSince,
    Set<int>? claimedMilestones,
    bool? hasJustLost,
  }) => CampaignProgress(
    cleared: cleared ?? this.cleared,
    difficulty: difficulty ?? this.difficulty,
    idleSince: idleSince ?? this.idleSince,
    claimedMilestones: claimedMilestones ?? this.claimedMilestones,
    keptUnlocks: keptUnlocks,
    hasJustLost: hasJustLost ?? this.hasJustLost,
  );

  static Difficulty? _below(Difficulty difficulty) => switch (difficulty) {
    Difficulty.normal => null,
    Difficulty.hard => Difficulty.normal,
    Difficulty.nightmare => Difficulty.hard,
  };
}
