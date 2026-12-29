import '../../../../core/entities/reward.dart';
import 'battle_member.dart';
import 'battle_report.dart';
import 'battle_rules.dart';

/// Một bên của trận: tên hiện trên màn và đội hình.
class BattleSide {
  const BattleSide({
    required this.name,
    required this.power,
    required this.members,
  });

  final String name;
  final int power;
  final List<BattleMember> members;
}

/// Một trận cần đánh, do ải, tháp hoặc võ đài tạo ra. Màn trận không biết trận
/// thuộc về đâu, chỉ diễn rồi gọi [settle].
class BattleMission {
  const BattleMission({
    required this.title,
    required this.ally,
    required this.enemy,
    required this.settle,
    this.storyChapter,
    this.rules = BattleRules.none,
    this.ruleText,
    this.seed,
  });

  final String title;
  final BattleSide ally;
  final BattleSide enemy;

  /// Chương có hội thoại trước trận này; null thì vào đánh ngay.
  final int? storyChapter;

  final BattleRules rules;

  /// Một câu nhắc luật riêng, hiện trong trận.
  final String? ruleText;

  /// Hạt giống cố định khi cùng cách xếp phải ra cùng kết quả.
  final int? seed;

  /// Ghi kết quả vào tiến trình. Màn trận gọi đúng một lần cho mỗi trận.
  final BattleOutcome Function(BattleReport report) settle;
}

class BattleOutcome {
  const BattleOutcome({
    this.reward = Reward.none,
    this.next,
    this.nextLabel,
    this.retry,
    this.leaveRoute,
    this.leaveArgument,
    this.leaveLabel,
    this.reportRoute,
    this.reportArgument,
  });

  final Reward reward;

  /// Trận kế tiếp khi thắng; null thì chỉ có nút quay về.
  final BattleMission Function()? next;
  final String? nextLabel;

  /// Đánh lại với đội hình mới nhất; null thì hết lượt.
  final BattleMission Function()? retry;

  /// Màn mở ra sau khi rời trận, như lời kết chương.
  final String? leaveRoute;
  final Object? leaveArgument;

  /// Tên nút rời trận khi không quay về bản đồ.
  final String? leaveLabel;

  /// Màn kết quả riêng, thay cho bảng thắng thua chung.
  final String? reportRoute;
  final Object? reportArgument;
}
