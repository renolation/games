import '../../../../core/random/game_random.dart';
import '../entities/pass_node.dart';
import '../entities/pass_rules.dart';

/// Dựng bản đồ của một quan từ hạt giống của chuyến. Chặng nào cũng dẫn tới
/// trùm, và ngay trước trùm luôn là trạm nghỉ hoặc thương nhân.
abstract final class PassMap {
  static const _widths = [1, 2, 3, 3, 2, 1];

  static List<List<PassNode>> build(int seed, int pass) {
    final random = GameRandom(seed ^ (pass + 1) * 0x9E3779B1);
    for (var i = 0; i < 4; i++) {
      random.nextDouble();
    }
    List<NodeKind> shuffled(List<NodeKind> kinds) {
      final rest = [...kinds];
      return [
        for (final _ in kinds) rest.removeAt(random.nextInt(rest.length)),
      ];
    }

    final layers = [
      [NodeKind.battle],
      shuffled([
        NodeKind.battle,
        if (random.nextBool()) NodeKind.event else NodeKind.battle,
      ]),
      shuffled([NodeKind.battle, NodeKind.elite, NodeKind.event]),
      shuffled([
        NodeKind.battle,
        NodeKind.elite,
        if (random.nextBool()) NodeKind.battle else NodeKind.rest,
      ]),
      shuffled([NodeKind.rest, NodeKind.merchant]),
      [NodeKind.boss],
    ];
    return [
      for (final (layer, kinds) in layers.indexed)
        [
          for (final (index, kind) in kinds.indexed)
            PassNode(kind, {
              if (layer < PassRules.layers - 1)
                ..._links(index, kinds.length, _widths[layer + 1], random),
            }),
        ],
    ];
  }

  static Iterable<int> _links(
    int index,
    int width,
    int nextWidth,
    GameRandom random,
  ) {
    if (nextWidth > width) return [index, index + 1];
    if (nextWidth < width) {
      return {
        (index - 1).clamp(0, nextWidth - 1),
        index.clamp(0, nextWidth - 1),
      };
    }
    final side = random.nextBool() ? index + 1 : index - 1;
    return [index, if (side >= 0 && side < nextWidth) side];
  }
}
