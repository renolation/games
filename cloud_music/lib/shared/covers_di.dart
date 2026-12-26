import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/core_di.dart';
import '../core/covers/cover_palette.dart';
import '../core/covers/cover_ref.dart';

final coverFileProvider = FutureProvider.autoDispose
    .family<File?, (CoverRef, CoverSize)>((ref, request) async {
      final (cover, size) = request;
      final file = await ref.watch(coverRepositoryProvider).file(cover, size);
      if (!ref.mounted) return file;
      if (file != null) {
        ref.keepAlive();
      } else {
        // Thử lại sau, ví dụ khi vừa có mạng trở lại.
        final timer = Timer(const Duration(minutes: 2), ref.invalidateSelf);
        ref.onDispose(timer.cancel);
      }
      return file;
    });

/// Màu lấy từ ảnh bìa, đọc trên bản thu nhỏ 24x24.
final coverPaletteProvider = FutureProvider.autoDispose
    .family<CoverPalette?, CoverRef>((ref, cover) async {
      final file = await ref.watch(
        coverFileProvider((cover, CoverSize.thumb)).future,
      );
      if (file == null) return null;
      try {
        final codec = await ui.instantiateImageCodec(
          await file.readAsBytes(),
          targetWidth: 24,
          targetHeight: 24,
        );
        final image = (await codec.getNextFrame()).image;
        final pixels = await image.toByteData();
        image.dispose();
        codec.dispose();
        if (pixels == null) return null;
        if (ref.mounted) ref.keepAlive();
        return CoverPalette.fromPixels(pixels.buffer.asUint8List());
      } on Object {
        // Server trả về ảnh hỏng.
        return null;
      }
    });
