import 'dart:io';
import 'dart:ui' as ui;

import 'package:cloud_music/core/constants/app_strings.dart';
import 'package:cloud_music/features/lyrics/domain/entities/lyrics.dart';
import 'package:cloud_music/features/playback/domain/audio_engine.dart';
import 'package:cloud_music/features/playback/playback_di.dart';
import 'package:cloud_music/features/playback/presentation/widgets/seek_bar.dart';
import 'package:cloud_music/features/playlists/domain/entities/auto_playlist.dart';
import 'package:cloud_music/features/playlists/playlists_di.dart';
import 'package:cloud_music/features/playlists/presentation/widgets/auto_playlist_style.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';

/// Đi qua mọi màn như người dùng thật. Tràn chữ hay lỗi vẽ làm test hỏng.
///
/// Đặt SCREENSHOT_DIR để lưu ảnh từng màn mà soát bằng mắt. Không dùng golden
/// vì chữ vẽ trên máy Mac và Linux lệch nhau vài điểm ảnh.
final _screenshots = Platform.environment['SCREENSHOT_DIR'];

Future<void> shootScreen(WidgetTester tester, String name) async {
  expect(tester.takeException(), isNull, reason: name);
  if (_screenshots == null) return;
  final layer = tester.binding.renderViews.first.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final image = await layer.toImage(Offset.zero & tester.view.physicalSize);
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    File('$_screenshots/$name.png')
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(bytes!.buffer.asUint8List());
  });
}

const _lines = [
  'The harbour hums a quiet tune',
  'Ropes are slack beneath the moon',
  '',
  'I count the windows, one by one',
  'Until the last boat home is gone',
  'Hold the lantern, hold it high',
  'Paint a road across the sky',
  'We were never good at leaving',
  'But the tide keeps its own time',
];

void testTour(
  String label, {
  String theme = 'light',
  Size size = const Size(390, 844),
  double text = 1,
}) {
  testWidgets('đi qua mọi màn: $label', (tester) async {
    final app = AppHarness(tester, theme: theme);
    app.server.lyrics.addAll({
      '0-1': Lyrics.synced([
        for (final (i, line) in _lines.indexed)
          LyricLine(line, start: Duration(seconds: 60 + i * 6)),
      ]),
      '0-2': Lyrics.plain(_lines),
    });
    await app.start(size: size, text: text);
    Future<void> shoot(String name) => shootScreen(tester, '$label/$name');
    await tester.runAsync(
      () => app.container.read(playlistRepositoryProvider).syncAccount('a'),
    );
    await app.settleAll();
    await shoot('01-library');

    await app.tap(find.text('Harbour Lights').last);
    await shoot('02-album');
    await app.tap(find.text('Last Boat Home').last);
    app.engine.emit(
      EnginePhase.ready,
      position: const Duration(seconds: 84),
      duration: const Duration(seconds: 259),
    );
    await app.settleAll();
    await shoot('03-album-playing');

    await app.tap(find.text('Mira Solen').last);
    // Bài kế tiếp nằm ngay dưới ảnh bìa, và chỉ có tên bài.
    expect(find.text('Salt on the Rail').last, findsOneWidget);
    await shoot('04-player');
    final seekBar = tester.getRect(find.byType(SeekBar));
    await tester.ensureVisible(find.byTooltip(AppStrings.lyrics));
    await app.tap(find.byTooltip(AppStrings.lyrics));
    // Hai màn dùng chung khung nút, chuyển qua lại không được nhảy.
    if (size.height > 800) {
      expect(tester.getRect(find.byType(SeekBar).last), seekBar);
    }
    await shoot('04-player-lyrics');
    await app.tap(find.byTooltip(AppStrings.next).last);
    await shoot('04-player-lyrics-plain');
    await app.tap(find.byTooltip(AppStrings.next).last);
    expect(find.text(AppStrings.noLyrics), findsOneWidget);
    await shoot('04-player-lyrics-none');
    app.server.isReachable = false;
    await app.tap(find.byTooltip(AppStrings.next).last);
    expect(find.text(AppStrings.tryAgain), findsOneWidget);
    await shoot('04-player-lyrics-error');
    app.server.isReachable = true;
    await app.tap(find.text(AppStrings.tryAgain));
    expect(find.text(AppStrings.noLyrics), findsOneWidget);
    for (var i = 0; i < 3; i++) {
      await app.tap(find.byTooltip(AppStrings.previous).last);
    }
    app.engine.emit(
      EnginePhase.ready,
      position: const Duration(seconds: 84),
      duration: const Duration(seconds: 259),
    );
    await app.settleAll();
    await app.tap(find.byTooltip(AppStrings.close).last);
    await app.tap(find.byTooltip(AppStrings.more).last);
    await shoot('05-actions');
    await tester.ensureVisible(find.text(AppStrings.songDetails));
    await app.tap(find.text(AppStrings.songDetails));
    await shoot('05-details');
    await tester.tapAt(const Offset(20, 20));
    await app.settleAll();
    await app.tap(find.byTooltip(AppStrings.addFavourite));
    expect(app.server.starCalls, [('0-1', true)]);
    await shoot('05-player-favourite');
    await tester.ensureVisible(find.byTooltip(AppStrings.soundAndEqualizer));
    await app.tap(find.byTooltip(AppStrings.soundAndEqualizer));
    await shoot('05-sound-off');
    await app.tap(find.text(AppStrings.presetBass));
    await shoot('05-sound');
    // Kéo bằng tay thì trúng thanh trượt của các dải.
    final sound = tester
        .stateList<ScrollableState>(find.byType(Scrollable).hitTestable())
        .firstWhere((list) => list.position.axis == Axis.vertical);
    sound.position.jumpTo(sound.position.maxScrollExtent);
    await app.settleAll();
    await shoot('05-sound-end');
    await tester.ensureVisible(find.text(AppStrings.highResolution));
    await app.settleAll();
    await app.tap(find.text(AppStrings.highResolution));
    expect(app.soundOutput.last.highResolution, isTrue);
    expect(app.soundOutput.last.filters, isNotEmpty);
    await shoot('05-sound-high-resolution');

    final list = find.byType(ListView).last;
    await tester.scrollUntilVisible(
      find.text(AppStrings.headphoneProfile),
      -100,
      scrollable: find
          .descendant(of: list, matching: find.byType(Scrollable))
          .first,
    );
    await app.settleAll();
    await app.tap(find.text(AppStrings.headphoneProfile));
    app.profilePicker.answer('notes.txt', 'hello');
    await app.tap(find.text(AppStrings.importProfile));
    expect(find.text(AppStrings.profileUnreadable), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await app.settleAll();
    app.profilePicker.answer(
      'Mira One ParametricEQ.txt',
      'Preamp: -6.1 dB\nFilter 1: ON LSC Fc 105 Hz Gain 5.5 dB Q 0.70\n',
    );
    await app.tap(find.text(AppStrings.importProfile));
    expect(find.text('Mira One'), findsOneWidget);
    expect(find.text('1 filter, −6.1 dB'), findsOneWidget);
    await shoot('05-sound-profiles');
    await app.tap(find.byTooltip(AppStrings.back).last);
    expect(find.text('Mira One'), findsOneWidget);
    await shoot('05-sound-with-profile');
    // Máy từ chối thì công tắc tự tắt và app nói một câu.
    app.soundOutput.refuse();
    await app.settleAll();
    expect(app.soundOutput.last.highResolution, isFalse);
    expect(find.text(AppStrings.highResolutionRefused), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await app.settleAll();
    await app.tap(find.byTooltip(AppStrings.back).last);
    await tester.ensureVisible(find.byTooltip(AppStrings.queue));
    await app.tap(find.byTooltip(AppStrings.queue));
    await shoot('06-queue');
    await app.tap(find.byTooltip(AppStrings.close).last);

    app.server.isReachable = false;
    app.engine.fail();
    await app.settleAll();
    expect(find.text(AppStrings.playDownloaded), findsOneWidget);
    await shoot('07-waiting');
    app.server.isReachable = true;
    await tester.runAsync(
      () => app.container.read(playbackControllerProvider).pause(),
    );
    await app.settleAll();
    await tester.ensureVisible(find.byTooltip(AppStrings.close).last);
    await app.tap(find.byTooltip(AppStrings.close).last);

    await tester.ensureVisible(find.text(AppStrings.download));
    await app.tap(find.text(AppStrings.download));
    await app.tap(find.text(AppStrings.downloads).last);
    await shoot('08-downloads');

    await app.tap(find.text(AppStrings.search).last);
    await tester.enterText(find.byType(TextField), 'harb');
    await tester.pump(const Duration(milliseconds: 200));
    await app.settleAll();
    await shoot('09-search');

    await app.tap(find.text(AppStrings.sources).last);
    await shoot('10-sources');
    await app.tap(find.byTooltip(AppStrings.settings));
    await shoot('11-settings');
    await app.tap(find.byTooltip(AppStrings.back));
    await tester.ensureVisible(find.text(AppStrings.addSource));
    await app.tap(find.text(AppStrings.addSource));
    await shoot('12-connect');
    await app.tap(find.byTooltip(AppStrings.back));

    await app.tap(find.text(AppStrings.library).last);
    await app.tap(find.text(AppStrings.library).last);
    await app.tap(find.text(AppStrings.artists).last);
    await shoot('13-artists');
    await app.tap(find.text('Ada Voss').last);
    await shoot('14-artist');
    await app.tap(find.byTooltip(AppStrings.back));
    await tester.ensureVisible(find.text(AppStrings.songs));
    await app.tap(find.text(AppStrings.songs));
    await shoot('15-songs');
    await app.tap(find.text(AppStrings.playlists));
    await shoot('16-playlists');
    for (final (i, list) in AutoPlaylist.values.indexed) {
      await tester.ensureVisible(find.text(list.title));
      await app.tap(find.text(list.title));
      await shoot('16-auto-$i');
      await app.tap(find.byTooltip(AppStrings.back));
    }
    await tester.dragUntilVisible(
      find.text('Sunday drive'),
      find.byType(CustomScrollView).hitTestable().first,
      const Offset(0, -80),
    );
    await app.settleAll();
    await app.tap(find.text('Sunday drive'));
    await shoot('17-playlist');
    await app.tap(find.text(AppStrings.addSongs));
    await app.tap(find.byType(Checkbox).first);
    await app.tap(find.byType(Checkbox).at(1));
    await shoot('18-select');
    await app.tap(find.text('Add 2 songs'));
    expect(app.server.playlists['p1'], hasLength(9));
    await app.stop();
  });
}
