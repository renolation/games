import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/covers/cover_ref.dart';
import '../../core/theme/app_colors.dart';
import '../covers_di.dart';
import 'app_logo.dart';

/// Ảnh bìa vuông. Đang tải thì hiện ô nhạc nền xám, không có ảnh thì hiện logo
/// app. Tách hai trạng thái để logo không nháy lên trước ảnh thật.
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
    final request = cover == null
        ? null
        : ref.watch(coverFileProvider((cover, size)));
    final file = request?.value;
    // Trong lúc chờ ảnh lớn thì hiện tạm ảnh nhỏ đã có sẵn.
    final preview = cover == null || size == CoverSize.thumb || file != null
        ? null
        : ref.watch(coverFileProvider((cover, CoverSize.thumb)));
    final shown = file ?? preview?.value;
    final isLoading = _isPending(request) || _isPending(preview);
    final image = shown == null
        ? (isLoading ? const _Placeholder() : const LogoCover())
        : Image.file(
            shown,
            fit: BoxFit.cover,
            gaplessPlayback: true,
            excludeFromSemantics: true,
            cacheWidth: size.pixels,
            errorBuilder: (_, _, _) => const LogoCover(),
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

  /// Lần đầu chưa có câu trả lời. Các lần thử lại sau đó giữ nguyên logo.
  static bool _isPending(AsyncValue<Object?>? value) =>
      value != null && !value.hasValue && !value.hasError;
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
