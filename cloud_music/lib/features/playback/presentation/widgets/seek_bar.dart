import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format.dart';
import '../../playback_di.dart';

/// Thanh tua. Phần xám đậm là đoạn đã tải sẵn.
class SeekBar extends ConsumerStatefulWidget {
  const SeekBar({super.key, this.quality});

  /// Định dạng ngắn, hiện giữa hai mốc thời gian.
  final String? quality;

  @override
  ConsumerState<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends ConsumerState<SeekBar> {
  /// Đang kéo thì hiện chỗ ngón tay, chưa tua cho tới khi thả.
  double? _dragged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final state = ref.watch(playbackPositionProvider);
    final max = state.duration.inMilliseconds.toDouble();
    final position = (_dragged ?? state.position.inMilliseconds.toDouble())
        .clamp(0.0, max);
    final shown = Duration(milliseconds: position.round());
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // Vùng chạm cao 48 nhưng thanh chỉ cao 4, nên chữ nằm gối lên phần dưới
    // của vùng chạm để không bị đẩy ra xa thanh.
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 33),
          child: Row(
            children: [
              Text(formatDuration(shown), style: style),
              Expanded(
                child: Text(
                  widget.quality ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: style,
                ),
              ),
              Text(formatDuration(state.duration), style: style),
            ],
          ),
        ),
        SliderTheme(
          data: SliderThemeData(
            trackHeight: 4,
            activeTrackColor: colors.accent,
            thumbColor: colors.accent,
            secondaryActiveTrackColor: colors.control,
            inactiveTrackColor: colors.outline,
            overlayColor: colors.accent.withValues(alpha: 0.15),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 24),
            trackShape: const _FullWidthTrackShape(),
          ),
          child: Slider(
            max: max > 0 ? max : 1,
            value: position,
            secondaryTrackValue: state.buffered.inMilliseconds.toDouble().clamp(
              position,
              max > position ? max : position,
            ),
            semanticFormatterCallback: (_) =>
                '${AppStrings.seekLabel}, ${formatDuration(shown)}',
            onChanged: max > 0
                ? (value) => setState(() => _dragged = value)
                : null,
            onChangeEnd: (value) {
              unawaited(
                ref
                    .read(playbackControllerProvider)
                    .seek(Duration(milliseconds: value.round())),
              );
              setState(() => _dragged = null);
            },
          ),
        ),
      ],
    );
  }
}

/// Thanh trượt mặc định thụt vào hai bên để chừa chỗ cho nút kéo.
class _FullWidthTrackShape extends RoundedRectSliderTrackShape {
  const _FullWidthTrackShape();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    required SliderThemeData sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    final height = sliderTheme.trackHeight!;
    return Rect.fromLTWH(
      offset.dx,
      offset.dy + (parentBox.size.height - height) / 2,
      parentBox.size.width,
      height,
    );
  }
}
