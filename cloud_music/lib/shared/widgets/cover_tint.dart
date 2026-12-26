import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/covers/cover_palette.dart';
import '../../core/covers/cover_ref.dart';
import '../../core/theme/app_colors.dart';
import '../covers_di.dart';

/// Nền chuyển từ màu ảnh bìa về màu nền của app. Màu đã được pha sao cho chữ
/// phụ, là chữ nhạt nhất trên nền này, vẫn đọc được.
class CoverTint extends ConsumerWidget {
  const CoverTint({super.key, required this.cover, required this.child});

  final CoverRef? cover;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final cover = this.cover;
    final palette = cover == null
        ? null
        : ref.watch(coverPaletteProvider(cover)).value;
    final tint = palette == null
        ? colors.background
        : Color(
            CoverPalette.readableTint(
              palette.background,
              base: colors.background.toARGB32(),
              text: colors.textMuted.toARGB32(),
            ),
          );
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.42],
          colors: [tint, colors.background],
        ),
      ),
      child: child,
    );
  }
}
