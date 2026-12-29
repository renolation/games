/// Người chơi đã rút tới đâu.
class RecruitState {
  const RecruitState({
    this.total = 0,
    this.sinceSsr = 0,
    this.isFocusSure = false,
    this.freeDay = 0,
    this.claimedMilestones = 0,
    this.hasDrawnTen = false,
  });

  final int total;

  /// Số lượt từ SSR gần nhất.
  final int sinceSsr;

  /// SSR trước ở đài Tâm Điểm trượt tướng tâm điểm, nên SSR kế chắc chắn trúng.
  final bool isFocusSure;

  /// Ngày đã dùng lượt miễn phí gần nhất.
  final int freeDay;
  final int claimedMilestones;
  final bool hasDrawnTen;

  RecruitState copyWith({
    int? total,
    int? sinceSsr,
    bool? isFocusSure,
    int? freeDay,
    int? claimedMilestones,
    bool? hasDrawnTen,
  }) => RecruitState(
    total: total ?? this.total,
    sinceSsr: sinceSsr ?? this.sinceSsr,
    isFocusSure: isFocusSure ?? this.isFocusSure,
    freeDay: freeDay ?? this.freeDay,
    claimedMilestones: claimedMilestones ?? this.claimedMilestones,
    hasDrawnTen: hasDrawnTen ?? this.hasDrawnTen,
  );
}
