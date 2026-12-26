import 'package:cloud_music/core/constants/app_strings.dart';
import 'package:cloud_music/features/local_music/domain/local_music_device.dart';
import 'package:cloud_music/features/playback/playback_di.dart';
import 'package:cloud_music/features/playlists/playlists_di.dart';
import 'package:cloud_music/features/sources/domain/entities/source_exception.dart';
import 'package:cloud_music/shared/widgets/track_row.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import 'app_harness.dart';
import 'tour.dart';

void main() {
  final files = [
    localSong('1', title: 'Pilot Book', no: 1),
    localSong('2', title: 'Tidewater', no: 2),
    localSong(
      '3',
      title: 'Voice memo',
      artist: null,
      album: 'Download',
      albumId: '8',
      folder: 'Download',
    ),
  ];

  void tour(
    String label, {
    String theme = 'light',
    Size size = const Size(390, 844),
    double text = 1,
  }) {
    testWidgets('không có server, đi qua mọi màn: $label', (tester) async {
      final device = FakeDevice(current: MusicAccess.denied)
        ..answer = MusicAccess.denied;
      final app = AppHarness(
        tester,
        theme: theme,
        isConnected: false,
        device: device,
      );
      Future<void> shoot(String name) =>
          shootScreen(tester, 'local-$label/$name');
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await app.tap(finder);
      }

      await app.start(size: size, text: text);
      expect(device.requests, 1);
      expect(find.text(AppStrings.localFirstTitle), findsOneWidget);
      await shoot('01-first');

      device.answer = MusicAccess.blocked;
      await tap(find.text(AppStrings.allowAccess));
      await shoot('02-blocked');
      await tap(find.text(AppStrings.openSettings));
      expect(device.settingsOpened, 1);

      // Cho phép trong cài đặt rồi quay lại app, máy chưa có bài nào.
      device.current = MusicAccess.granted;
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await app.settleAll();
      expect(find.text(AppStrings.localEmptyTitle), findsOneWidget);
      await shoot('03-empty');

      device.failure = SourceErrorKind.phoneScan;
      await tap(find.text(AppStrings.scanAgain));
      expect(find.text(AppStrings.errorPhoneScan), findsOneWidget);
      device
        ..failure = null
        ..files = files;
      await tap(find.text(AppStrings.scanAgain));
      expect(find.text('3 songs on this phone'), findsOneWidget);
      await shoot('04-library');

      await tap(find.text('Harbour Lights').last);
      expect(find.text(AppStrings.download), findsNothing);
      await shoot('05-album');
      await app.tap(find.text('Pilot Book'));
      expect(app.engine.loads.last.source.scheme, 'content');
      await tap(find.byTooltip(AppStrings.more).last);
      expect(find.text(AppStrings.download), findsNothing);
      await shoot('06-actions');
      await tap(find.text(AppStrings.addToPlaylist));
      await tester.enterText(find.byType(TextField), 'Trip');
      await app.tap(find.text(AppStrings.save));

      // Chờ thông báo tắt, nó đang che nút ở cuối màn.
      await tester.pump(const Duration(seconds: 5));
      await app.settleAll();
      await app.tap(find.text('Pilot Book').last);
      await tap(find.byTooltip(AppStrings.lyrics));
      expect(find.text(AppStrings.noLyricsBodyLocal), findsOneWidget);
      await shoot('07-lyrics');
      // Đóng màn lời, rồi đóng màn đang phát.
      await tap(find.byTooltip(AppStrings.close).last);
      await tap(find.byTooltip(AppStrings.close).last);

      await app.tap(find.text(AppStrings.downloads).last);
      expect(find.text(AppStrings.emptyDownloadsLocal), findsOneWidget);
      await shoot('08-downloads');

      await app.tap(find.text(AppStrings.sources).last);
      expect(find.text('3 songs, scanned today'), findsOneWidget);
      await shoot('09-sources');
      await app.tap(find.byTooltip(AppStrings.settings));
      expect(find.text(AppStrings.wifiOnly), findsNothing);
      await app.tap(find.byTooltip(AppStrings.back));

      await app.tap(find.text(AppStrings.library).last);
      await app.tap(find.byTooltip(AppStrings.back));
      await tap(find.text(AppStrings.playlists));
      // Bốn ô tự động đứng trên, màn nhỏ thì playlist nằm dưới mép.
      await tester.dragUntilVisible(
        find.text('Trip'),
        find.byType(CustomScrollView).hitTestable().first,
        const Offset(0, -80),
      );
      await app.settleAll();
      await app.tap(find.text('Trip'));
      expect(find.text('Tidewater'), findsWidgets);
      await shoot('10-playlist');

      await app.tap(find.text(AppStrings.sources).last);
      await app.tap(find.byType(Switch));
      expect(app.container.read(playbackProvider).queue.isEmpty, isTrue);
      await shoot('11-sources-off');
      await app.tap(find.text(AppStrings.library).last);
      expect(find.text(AppStrings.phonePlaylistOff), findsOneWidget);
      expect(find.text(AppStrings.addSongs), findsNothing);
      await shoot('12-playlist-off');
      await app.tap(find.byTooltip(AppStrings.back));
      expect(find.text(AppStrings.showMySongs), findsOneWidget);
      await shoot('13-off');
      await app.stop();
    });
  }

  tour('light');
  tour('dark', theme: 'dark');
  tour('small', size: const Size(360, 640), text: 1.3);

  testWidgets('có server: tắt sẵn, bật lên thì gộp chung một thư viện', (
    tester,
  ) async {
    final app = AppHarness(tester, device: FakeDevice(files: files));
    await app.start();
    expect(app.device.scans, 0);
    await app.tap(find.text(AppStrings.sources).last);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await app.tap(find.byType(Switch));
    expect(find.text('3 songs, scanned today'), findsOneWidget);
    await shootScreen(tester, 'light/20-sources-both');
    await app.tap(find.text(AppStrings.library).last);
    expect(find.text('111 songs from 2 sources'), findsOneWidget);

    // Playlist trên server không nhận bài trong máy, và phải nói ra.
    await tester.runAsync(
      () => app.container.read(playlistRepositoryProvider).syncAccount('a'),
    );
    await app.tap(find.text(AppStrings.songs));
    await tester.scrollUntilVisible(
      find.text('Voice memo'),
      400,
      scrollable: find.byType(Scrollable).last,
    );
    await app.settleAll();
    await tester.ensureVisible(find.text('Voice memo'));
    await app.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text('Voice memo'),
          matching: find.byType(TrackRow),
        ),
        matching: find.byTooltip(AppStrings.more),
      ),
    );
    await app.tap(find.text(AppStrings.addToPlaylist));
    expect(find.text(AppStrings.phonePlaylistsOnly), findsOneWidget);
    expect(find.text('Sunday drive'), findsNothing);
    await shootScreen(tester, 'light/21-no-mixing');
    await app.stop();
  });
}
