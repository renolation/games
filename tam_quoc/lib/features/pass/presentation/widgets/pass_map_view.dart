import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/drawing/game_icon.dart';
import '../../../../core/widgets/coach_target.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../domain/entities/pass_node.dart';

/// Bản đồ một quan: đi từ dưới lên, trùm ở trên cùng.
class PassMapView extends StatelessWidget {
  const PassMapView({
    required this.layers,
    required this.path,
    required this.choices,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<List<PassNode>> layers;
  final List<int> path;
  final Set<int> choices;
  final int? selected;
  final ValueChanged<int> onSelected;

  static const _node = 46.0;
  static const _boss = 58.0;
  static const _label = 20.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final step = (box.maxHeight - _boss - _label) / (layers.length - 1);
      // Máy thấp thì chặng nhỏ lại, để tên không đè lên chặng dưới.
      final node = (step - _label).clamp(30.0, _node);
      Offset centerOf(int layer, int index) => Offset(
        box.maxWidth / 2 +
            (index - (layers[layer].length - 1) / 2) *
                (layers[layer].length > 2 ? 0.31 : 0.36) *
                box.maxWidth,
        box.maxHeight - _label - node / 2 - step * layer,
      );
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _RoadPainter(layers, path, centerOf)),
          ),
          for (final (layer, nodes) in layers.indexed)
            for (final (index, it) in nodes.indexed)
              Positioned(
                left: centerOf(layer, index).dx - 48,
                top:
                    centerOf(layer, index).dy -
                    (it.kind == NodeKind.boss ? _boss : node) / 2,
                width: 96,
                child: _Node(
                  node: it,
                  size: it.kind == NodeKind.boss ? _boss : node,
                  isPassed: layer < path.length && path[layer] == index,
                  isOpen: layer == path.length && choices.contains(index),
                  isReachable: layer >= path.length && _leadsTo(layer, index),
                  isSelected: layer == path.length && selected == index,
                  onTap: () => onSelected(index),
                ),
              ),
        ],
      );
    },
  );

  /// Từ chỗ đang đứng còn đi tới chặng này được không.
  bool _leadsTo(int layer, int index) {
    var open = choices;
    for (var at = path.length; at < layer; at++) {
      open = {for (final it in open) ...layers[at][it].next};
    }
    return open.contains(index);
  }
}

class _Node extends StatelessWidget {
  const _Node({
    required this.node,
    required this.size,
    required this.isPassed,
    required this.isOpen,
    required this.isReachable,
    required this.isSelected,
    required this.onTap,
  });

  final PassNode node;
  final double size;
  final bool isPassed;
  final bool isOpen;
  final bool isReachable;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final label = AppStrings.passNode(node.kind);
    final view = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _colorOf(node.kind),
            border: Border.all(
              color: isSelected ? const Color(0xFFFFFFFF) : AppColors.gold,
              width: isSelected ? 4 : 3,
            ),
            boxShadow: [
              if (isOpen)
                const BoxShadow(color: Color(0x99F2C14E), blurRadius: 14),
            ],
          ),
          child: isPassed
              ? const Icon(
                  Icons.check_rounded,
                  size: 30,
                  color: Color(0xFFFFFFFF),
                )
              : GameIconView(_iconOf(node.kind), size: size * 0.6),
        ),
        SizedBox(
          height: PassMapView._label,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: AppTextStyles.body.copyWith(
                fontSize: 15,
                height: 1.1,
                color: AppColors.textOnDark,
                shadows: AppTextStyles.inkOutline,
              ),
            ),
          ),
        ),
      ],
    );
    if (!isOpen) {
      return Opacity(opacity: isPassed || isReachable ? 1 : 0.4, child: view);
    }
    final button = GameTap(
      onTap: onTap,
      selected: isSelected,
      label: label,
      child: view,
    );
    return isSelected ? CoachTarget('pass.node', child: button) : button;
  }

  static Color _colorOf(NodeKind kind) => switch (kind) {
    NodeKind.battle => const Color(0xFF2F5D86),
    NodeKind.elite || NodeKind.boss => const Color(0xFF8E2A1E),
    NodeKind.rest => const Color(0xFF2F6B4C),
    NodeKind.merchant => const Color(0xFF8A5A1E),
    NodeKind.event => const Color(0xFF6F4C93),
  };

  static GameIcon _iconOf(NodeKind kind) => switch (kind) {
    NodeKind.battle => GameIcon.weapon,
    NodeKind.elite => GameIcon.swords,
    NodeKind.rest => GameIcon.camp,
    NodeKind.merchant => GameIcon.bag,
    NodeKind.event => GameIcon.scroll,
    NodeKind.boss => GameIcon.helmet,
  };
}

class _RoadPainter extends CustomPainter {
  _RoadPainter(this.layers, this.path, this.centerOf);

  final List<List<PassNode>> layers;
  final List<int> path;
  final Offset Function(int layer, int index) centerOf;

  @override
  void paint(Canvas canvas, Size size) {
    final dash = Paint()
      ..color = const Color(0xCCE8D3A2)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final done = Paint()
      ..color = AppColors.gold
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    for (var layer = 0; layer < layers.length - 1; layer++) {
      for (final (index, node) in layers[layer].indexed) {
        for (final next in node.next) {
          final from = centerOf(layer, index);
          final to = centerOf(layer + 1, next);
          final isWalked =
              layer + 1 < path.length &&
              path[layer] == index &&
              path[layer + 1] == next;
          if (isWalked) {
            canvas.drawLine(from, to, done);
            continue;
          }
          final length = (to - from).distance;
          final unit = (to - from) / length;
          for (var at = 0.0; at < length; at += 14) {
            canvas.drawLine(from + unit * at, from + unit * (at + 6), dash);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(_RoadPainter old) =>
      old.layers != layers || old.path != path;
}
