import 'dart:io';

import 'package:cloud_music/core/constants/app_strings.dart';
import 'package:cloud_music/features/downloads/downloads_di.dart';
import 'package:cloud_music/features/library/domain/entities/media_key.dart';
import 'package:cloud_music/features/library/library_di.dart';
import 'package:cloud_music/features/playback/domain/audio_engine.dart';
import 'package:cloud_music/features/playback/playback_di.dart';
import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:material_ui/material_ui.dart';

import '../../test/screens/app_harness.dart';
import '../../test/screens/tour.dart';
import 'sample_library.dart';

/// Chụp màn hình thật của app cho trang cửa hàng. Chạy bằng make_listing.sh.
void main() {
  final covers = {
    for (final file in Directory(
      Platform.environment['COVERS_DIR']!,
    ).listSync())
      file.uri.pathSegments.last.split('.').first: File(file.path),
  };
  const size = Size(400, 765);

  AppHarness harness(WidgetTester tester, String theme) => AppHarness(
    tester,
    theme: theme,
    covers: covers,
    fill: fillSampleLibrary,
    songMegabytes: songMegabytes,
  );

  Future<void> openAlbum(AppHarness app, String title) =>
      app.tap(find.text(title).last);

  Future<void> playLastBoatHome(AppHarness app) async {
    await openAlbum(app, 'Harbour Lights');
    await app.tap(find.text('Last Boat Home').last);
    app.engine.emit(
      EnginePhase.ready,
      position: const Duration(seconds: 84),
      duration: const Duration(seconds: 240),
    );
    await app.settleAll();
  }

  testWidgets('dark', (tester) async {
    final app = harness(tester, 'dark');
    await app.start(size: size);
    await playLastBoatHome(app);
    await app.tap(find.text('Mira Solen').last);
    await shootScreen(tester, 'player');
    await app.tap(find.byTooltip(AppStrings.lyrics));
    await shootScreen(tester, 'lyrics');
    await app.stop();
  });

  testWidgets('light', (tester) async {
    final app = harness(tester, 'light');
    await app.start(size: size);
    await shootScreen(tester, 'library');
    await openAlbum(app, 'Harbour Lights');
    await shootScreen(tester, 'album');
    await app.tap(find.text('Last Boat Home').last);
    app.engine.emit(
      EnginePhase.ready,
      position: const Duration(seconds: 84),
      duration: const Duration(seconds: 240),
    );
    await app.settleAll();
    await tester.runAsync(
      () => app.container.read(playbackControllerProvider).pause(),
    );
    await app.tap(find.byTooltip(AppStrings.back).last);
    await tester.runAsync(() async {
      final library = app.container.read(libraryRepositoryProvider);
      // Thêm sau thì đứng trên, nên đi ngược để album đang nghe ở đầu.
      for (final id in ['6', '5', '4', '2', '1', '0']) {
        final tracks = await library.watchAlbumTracks(MediaKey('a', id)).first;
        await app.container.read(downloadRepositoryProvider).add(tracks);
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    });
    await app.settleAll();
    await app.tap(find.text(AppStrings.downloads).last);
    await shootScreen(tester, 'downloads');
    await app.tap(find.text(AppStrings.search).last);
    await tester.enterText(find.byType(TextField), 'har');
    await tester.pump(const Duration(milliseconds: 200));
    await app.settleAll();
    await shootScreen(tester, 'search');
    await app.stop();
  });

  testWidgets('connect', (tester) async {
    final app = AppHarness(tester, theme: 'dark', isConnected: false);
    await app.start(size: size);
    await app.tap(find.text(AppStrings.connectServer));
    await shootScreen(tester, 'connect');
    await app.stop();
  });
}
