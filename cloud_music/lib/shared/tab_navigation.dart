import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_routes.dart';
import '../features/library/domain/entities/artist.dart';
import '../features/library/domain/entities/media_key.dart';

enum AppTab { library, search, downloads, sources }

/// Tab đang mở. Mỗi tab có navigator riêng để giữ chỗ đang xem.
final tabProvider = NotifierProvider<TabNotifier, AppTab>(TabNotifier.new);

class TabNotifier extends Notifier<AppTab> {
  final navigators = {
    for (final tab in AppTab.values) tab: GlobalKey<NavigatorState>(),
  };

  @override
  AppTab build() => AppTab.library;

  /// Bấm lại tab đang mở thì về màn đầu của tab đó.
  void select(AppTab tab) {
    if (tab == state) {
      navigators[tab]!.currentState?.popUntil((route) => route.isFirst);
    }
    state = tab;
  }

  // Mở từ màn che cả thanh điều hướng, như màn Đang phát.
  void openAlbum(MediaKey key) => _open(AppRoutes.album, key);
  void openArtist(Artist artist) => _open(AppRoutes.artist, artist);

  void _open(String route, Object argument) {
    state = AppTab.library;
    unawaited(
      navigators[AppTab.library]!.currentState?.pushNamed(
        route,
        arguments: argument,
      ),
    );
  }
}
