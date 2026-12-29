import '../../../../core/entities/node_kind.dart';

export '../../../../core/entities/node_kind.dart';

/// Một chặng trên bản đồ. [next] là các chặng đi tới được ở tầng sau.
class PassNode {
  const PassNode(this.kind, this.next);

  final NodeKind kind;
  final Set<int> next;

  bool get isBattle => switch (kind) {
    NodeKind.battle || NodeKind.elite || NodeKind.boss => true,
    _ => false,
  };
}
