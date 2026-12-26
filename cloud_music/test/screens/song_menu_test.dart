import 'package:cloud_music/core/constants/app_strings.dart';
import 'package:cloud_music/features/favourites/favourites_di.dart';
import 'package:cloud_music/features/library/domain/entities/media_key.dart';
import 'package:cloud_music/features/playback/playback_di.dart';
import 'package:cloud_music/features/sound/domain/equalizer.dart';
import 'package:cloud_music/features/sound/domain/sound_settings.dart';
import 'package:cloud_music/features/sound/sound_di.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import 'app_harness.dart';
import 'tour.dart';

void main() {
  testWidgets('tim ở màn Đang phát: lỗi thì trả lại và báo, được thì giữ', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.start();
    await app.tap(find.text('Harbour Lights').last);
    await app.tap(find.text('Pilot Book'));
    await app.tap(find.text('Pilot Book').last);

    app.server.isReachable = false;
    await app.tap(find.byTooltip(AppStrings.addFavourite));
    expect(find.text(AppStrings.errorUnreachable), findsOneWidget);
    expect(find.byTooltip(AppStrings.addFavourite), findsOneWidget);

    app.server.isReachable = true;
    await app.tap(find.byTooltip(AppStrings.addFavourite));
    expect(find.byTooltip(AppStrings.removeFavourite), findsOneWidget);
    expect(app.server.starred.keys, ['0-3']);
    await app.stop();
  });

  testWidgets('menu: nghe tiếp bài giống thế mà không phát lại từ đầu', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.start();
    await app.tap(find.text('Harbour Lights').last);
    await app.tap(find.text('Pilot Book'));
    final loads = app.engine.loads.length;
    await app.tap(find.byTooltip(AppStrings.more).at(4));
    await app.tap(find.text(AppStrings.playSimilar));
    final queue = app.container.read(playbackProvider).queue;
    expect(app.engine.loads.length, loads);
    expect(queue.current?.key, const MediaKey('a', '0-3'));
    // Cùng ca sĩ đứng trước, rồi mới tới cùng thể loại.
    expect(queue.upcoming.first.artist, 'Mira Solen');
    expect(queue.upcoming, hasLength(49));
    await app.stop();
  });

  testWidgets('từ màn Đang phát đi tới ca sĩ và album', (tester) async {
    final app = AppHarness(tester);
    await app.start();
    await app.tap(find.text('Harbour Lights').last);
    await app.tap(find.text('Pilot Book'));
    for (final (action, seen) in [
      (AppStrings.goToArtist, 'Harbour Lights 2'),
      (AppStrings.goToAlbum, 'Low Bridge'),
    ]) {
      await app.tap(find.text('Pilot Book').last);
      await app.tap(find.byTooltip(AppStrings.more).last);
      await app.tap(find.text(action));
      expect(find.byTooltip(AppStrings.close), findsNothing);
      expect(find.text(seen), findsWidgets);
    }
    await app.stop();
  });

  testWidgets('bài trong máy: có tim, không có nút tải, không gửi đi đâu', (
    tester,
  ) async {
    final app = AppHarness(
      tester,
      isConnected: false,
      device: FakeDevice(files: [localSong('1', title: 'Pilot Book')]),
    );
    await app.start();
    await app.tap(find.text('Harbour Lights').last);
    await app.tap(find.text('Pilot Book'));
    await app.tap(find.text('Pilot Book').last);
    expect(find.byTooltip(AppStrings.download), findsNothing);
    await app.tap(find.byTooltip(AppStrings.addFavourite));
    expect(app.server.starCalls, isEmpty);
    expect(
      await tester.runAsync(
        () => app.container.read(favouriteRepositoryProvider).watchKeys().first,
      ),
      {const MediaKey(MediaKey.localAccountId, '1')},
    );
    await app.stop();
  });

  Future<void> openSound(AppHarness app) async {
    await app.tap(find.text(AppStrings.sources).last);
    await app.tap(find.byTooltip(AppStrings.settings));
    await app.tap(find.text(AppStrings.soundAndEqualizer));
  }

  testWidgets('kéo một dải: thành Custom, bật lên, Reset thì phẳng', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.start();
    await openSound(app);
    SoundSettings settings() => app.container.read(soundProvider);
    expect(settings().isEqualizerOn, isFalse);
    await tester.drag(
      find.byKey(const ValueKey('band-0')),
      const Offset(0, -60),
    );
    await app.settleAll();
    expect(settings().isEqualizerOn, isTrue);
    expect(settings().preset, EqualizerPreset.custom);
    final gains = settings().curve.gainsFor(AppHarness.fullSound.equalizer!);
    expect(gains.first, greaterThan(5));
    expect(gains.skip(1), everyElement(0));
    await app.tap(find.text(AppStrings.reset));
    expect(settings().preset, EqualizerPreset.flat);
    await app.stop();
  });

  testWidgets('máy không hỗ trợ: nói rõ, không có công tắc chết', (
    tester,
  ) async {
    final app = AppHarness(
      tester,
      isConnected: false,
      sound: SoundCapabilities.none,
    );
    await app.start();
    await openSound(app);
    expect(find.text(AppStrings.noEqualizer), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    expect(find.byType(Slider), findsNothing);
    expect(find.text(AppStrings.reset), findsNothing);
    await shootScreen(tester, 'light/20-sound-unsupported');
    await app.stop();
  });

  testWidgets('màn hẹp chữ lớn: đủ mười dải, kéo được dải cuối', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.start(size: const Size(360, 640), text: 1.3);
    await openSound(app);
    await shootScreen(tester, 'small-large-text/20-sound-ten-bands');
    final last = find.byKey(const ValueKey('band-9'));
    expect(tester.getSize(last).width, greaterThanOrEqualTo(30));
    expect(tester.getRect(last).right, lessThanOrEqualTo(360 - 16));
    await tester.ensureVisible(last);
    await app.settleAll();
    await tester.drag(last, const Offset(0, -40));
    await app.settleAll();
    final settings = app.container.read(soundProvider);
    expect(
      settings.curve.gainsFor(EqualizerLayout.tenBands).last,
      greaterThan(3),
    );
    await app.stop();
  });
}
