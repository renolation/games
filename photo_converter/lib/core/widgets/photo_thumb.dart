import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app_colors.dart';
import '../app_text_styles.dart';
import '../platform/platform_providers.dart';

/// Square picture of a photo. Shows [label] for photos the phone cannot draw.
class PhotoThumb extends ConsumerStatefulWidget {
  const PhotoThumb(
    this.uri, {
    super.key,
    this.label = '',
    this.pixels = 256,
    this.keepsLast = false,
  });

  final String uri;
  final String label;
  final int pixels;

  /// Shows the picture before while the next one loads, where [uri] changes.
  final bool keepsLast;

  @override
  ConsumerState<PhotoThumb> createState() => _PhotoThumbState();
}

class _PhotoThumbState extends ConsumerState<PhotoThumb> {
  Uint8List? _last;

  @override
  Widget build(BuildContext context) {
    final bytes = ref.watch(thumbnailProvider((widget.uri, widget.pixels)));
    if (!bytes.isLoading) _last = bytes.value;
    final data = bytes.value ?? (widget.keepsLast ? _last : null);
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: ColoredBox(
        color: AppColors.subtle,
        child: data == null
            ? Center(
                child: bytes.isLoading
                    ? null
                    : FittedBox(
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: Text(
                            widget.label,
                            style: AppTextStyles.detail,
                          ),
                        ),
                      ),
              )
            : SizedBox.expand(
                child: Image.memory(
                  data,
                  fit: BoxFit.cover,
                  gaplessPlayback: true,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const SizedBox(),
                ),
              ),
      ),
    );
  }
}

/// Six photos next to each other, as a reminder of what a screen is about.
class ThumbStrip extends StatelessWidget {
  const ThumbStrip(this.photos, {super.key});

  static const count = 6;

  /// Address and label of each photo.
  final List<(String, String)> photos;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 4),
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: i < photos.length
                  ? PhotoThumb(photos[i].$1, label: photos[i].$2, pixels: 160)
                  : null,
            ),
          ),
        ],
      ],
    ),
  );
}
