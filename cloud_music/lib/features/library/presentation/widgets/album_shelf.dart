import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/covers/cover_palette.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/covers_di.dart';
import '../../../../shared/widgets/layout.dart';
import '../../domain/entities/album.dart';

/// Kệ gáy đĩa: album nghe gần đây đứng cạnh nhau như trên kệ thật.
class AlbumShelf extends StatelessWidget {
  const AlbumShelf(this.albums, {super.key});

  static const _height = 156.0;

  /// Cao thấp, dày mỏng khác nhau theo vị trí, để kệ trông tự nhiên mà không
  /// đổi mỗi lần vẽ lại.
  static const _heights = [0.94, 0.98, 0.89, 0.97, 0.93, 0.98, 0.88, 0.95];
  static const _widths = [44, 34, 50, 30, 42, 38, 28, 34];

  final List<Album> albums;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(screenPadding, 14, screenPadding, 0),
    child: Column(
      children: [
        SizedBox(
          height: _height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 6,
            children: [
              for (final (index, album) in albums.indexed)
                Expanded(
                  flex: _widths[index % _widths.length],
                  child: SizedBox(
                    height: _height * _heights[index % _heights.length],
                    child: _Spine(album),
                  ),
                ),
              // Ít album thì chừa kệ trống, không kéo gáy đĩa to ra.
              for (var i = albums.length; i < _widths.length; i++)
                Spacer(flex: _widths[i]),
            ],
          ),
        ),
        Container(height: 5, color: context.colors.text),
      ],
    ),
  );
}

class _Spine extends ConsumerWidget {
  const _Spine(this.album);

  final Album album;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cover = album.cover;
    final palette =
        (cover == null ? null : ref.watch(coverPaletteProvider(cover)).value) ??
        CoverPalette.fallback;
    return Semantics(
      button: true,
      label: '${album.title}, ${album.artist}',
      excludeSemantics: true,
      child: Material(
        color: Color(palette.background),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => unawaited(
            Navigator.of(context)
                .pushNamed(AppRoutes.album, arguments: album.key),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: RotatedBox(
              quarterTurns: 1,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  album.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  // Gáy đĩa có bề rộng cố định, chữ to hơn sẽ bị cắt.
                  textScaler: TextScaler.noScaling,
                  style: TextStyle(
                    fontSize: 15,
                    height: 1.1,
                    fontWeight: FontWeight.w700,
                    color: Color(palette.foreground),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
