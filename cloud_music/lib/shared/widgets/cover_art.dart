import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/covers/cover_ref.dart';
import '../../core/theme/app_colors.dart';
import '../covers_di.dart';

/// Ảnh bìa vuông. Chưa có ảnh thì hiện ô nhạc nền xám.
class CoverArt extends ConsumerWidget {
  const CoverArt(
    this.cover, {
    super.key,
    this.dimension,
    this.size = CoverSize.thumb,
    this.radius = 4,
  });

  final CoverRef? cover;

  /// Null thì giãn theo chỗ chứa.
  final double? dimension;
  final CoverSize size;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cover = this.cover;
    final file = cover == null
        ? null
        : ref.watch(coverFileProvider((cover, size))).value;
    // Trong lúc chờ ảnh lớn thì hiện tạm ảnh nhỏ đã có sẵn.
    final preview = cover == null || size == CoverSize.thumb || file != null
        ? null
        : ref.watch(coverFileProvider((cover, CoverSize.thumb))).value;
    final shown = file ?? preview;
    final image = shown == null
        ? const _Placeholder()
        : Image.file(
            shown,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            cacheWidth: size.pixels,
            errorBuilder: (_, _, _) => const _Placeholder(),
          );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: SizedBox(
        width: dimension,
        height: dimension,
        child: AspectRatio(aspectRatio: 1, child: image),
      ),
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: context.colors.surfaceMuted,
    child: LayoutBuilder(
      builder: (context, box) => Icon(
        Icons.music_note_rounded,
        size: box.maxWidth * 0.4,
        color: context.colors.control,
      ),
    ),
  );
}

/// Bốn ảnh bìa ghép lại; dưới bốn ảnh thì chỉ hiện ảnh đầu.
class MosaicCover extends StatelessWidget {
  const MosaicCover(this.covers, {super.key, required this.dimension});

  final List<CoverRef> covers;
  final double dimension;

  @override
  Widget build(BuildContext context) {
    if (covers.length < 4) {
      return CoverArt(covers.firstOrNull, dimension: dimension);
    }
    Widget row(int from) => Row(
      children: [
        for (final cover in covers.skip(from).take(2))
          CoverArt(cover, dimension: dimension / 2, radius: 0),
      ],
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: SizedBox.square(
        dimension: dimension,
        child: Column(children: [row(0), row(2)]),
      ),
    );
  }
}
