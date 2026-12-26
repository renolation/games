import 'package:cloud_music/core/constants/app_strings.dart';
import 'package:cloud_music/features/library/presentation/widgets/folder_rows.dart';
import 'package:cloud_music/features/local_music/domain/local_song.dart';
import 'package:cloud_music/features/playback/playback_di.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import 'app_harness.dart';
import 'tour.dart';

void main() {
  const longName =
      'Mira Solen - Harbour Lights (Deluxe Anniversary Edition) [24-bit 96 kHz]'
      ' Remastered 2024 Complete Sessions';
  LocalSong file(String path, {String? artist = 'Mira Solen'}) => LocalSong(
    id: path,
    title: 'Tag title',
    duration: const Duration(seconds: 240),
    artist: artist,
    album: 'Harbour Lights',
    albumId: '7',
    path: path,
    suffix: 'flac',
    bitDepth: 24,
    sampleRate: 96000,
  );
  final onPhone = [
    file('phone/Download/one.mp3'),
    file('phone/Music/A/two.mp3'),
    file('phone/Music/B/three.mp3'),
  ];
  final onCard = [
    file('9C33-6BBD/FLAC/Mira Solen/$longName/01 Deep.flac'),
    file('9C33-6BBD/FLAC/Mira Solen/02 Last Boat Home.flac'),
    file('9C33-6BBD/FLAC/Mira Solen/01 Slow Water.flac'),
    file('9C33-6BBD/FLAC/Mira Solen/track_04.flac', artist: null),
  ];

  void tour(
    String label, {
    String theme = 'light',
    Size size = const Size(390, 844),
    double text = 1,
  }) {
    testWidgets('duyệt theo thư mục: $label', (tester) async {
      final app = AppHarness(
        tester,
        theme: theme,
        isConnected: false,
        device: FakeDevice(files: [...onPhone, ...onCard]),
      );
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await app.tap(finder);
      }

      List<String> queue() => [
        for (final track in app.container.read(playbackProvider).queue.tracks)
          track.path!.split('/').last,
      ];

      await app.start(size: size, text: text);
      await tap(find.byTooltip(AppStrings.browseFolders));
      expect(find.text(AppStrings.sdCard), findsOneWidget);
      expect(find.text('2 songs in 2 folders'), findsOneWidget);
      await shootScreen(tester, 'folders-$label/01-browse');

      await tap(find.text('FLAC'));
      await tap(find.text('Mira Solen'));
      expect(find.text('4 songs, 16 min'), findsOneWidget);
      await shootScreen(tester, 'folders-$label/02-inside');

      await tap(find.text('01 Slow Water'));
      expect(queue(), [
        '01 Deep.flac',
        '01 Slow Water.flac',
        '02 Last Boat Home.flac',
        'track_04.flac',
      ]);
      expect(
        app.container.read(currentTrackProvider)?.path,
        endsWith('01 Slow Water.flac'),
      );
      await shootScreen(tester, 'folders-$label/03-playing');

      await tap(find.byTooltip(AppStrings.searchFolder));
      await tester.enterText(find.byType(TextField), 'boat');
      await app.settleAll();
      expect(find.byType(FileRow), findsOneWidget);
      await shootScreen(tester, 'folders-$label/04-search');
      await tap(find.byTooltip(AppStrings.close));

      await tap(find.text(AppStrings.play));
      expect(
        app.container.read(currentTrackProvider)?.path,
        endsWith('01 Deep.flac'),
      );
      await tap(find.text(longName));
      expect(find.text('1 song, 4 min'), findsOneWidget);
      await shootScreen(tester, 'folders-$label/05-long-name');
      // Bấm một tầng trên đường dẫn thì về đúng tầng đó.
      await tap(find.text('FLAC'));
      expect(find.text('4 songs, 16 min'), findsOneWidget);
      expect(find.text('Mira Solen'), findsWidgets);
      await tap(find.text(AppStrings.sdCard));
      expect(find.byTooltip(AppStrings.browseFolders), findsOneWidget);
      await app.stop();
    });
  }

  tour('light');
  tour('dark', theme: 'dark');
  tour('small', size: const Size(360, 640), text: 1.3);

  testWidgets('nhạc chỉ nằm ở một chỗ thì không hiện tên chỗ đó', (
    tester,
  ) async {
    final app = AppHarness(
      tester,
      isConnected: false,
      device: FakeDevice(files: onPhone),
    );
    await app.start();
    await app.tap(find.byTooltip(AppStrings.browseFolders));
    expect(find.text(AppStrings.thisPhone), findsNothing);
    expect(find.text('Download'), findsOneWidget);
    await app.stop();
  });

  testWidgets('chỉ có server thì không có nút thư mục', (tester) async {
    final app = AppHarness(tester);
    await app.start();
    expect(find.byTooltip(AppStrings.browseFolders), findsNothing);
    await app.stop();
  });
}
