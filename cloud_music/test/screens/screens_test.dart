import 'package:cloud_music/core/constants/app_strings.dart';
import 'package:cloud_music/core/network/network_monitor.dart';
import 'package:cloud_music/features/lyrics/domain/entities/lyrics.dart';
import 'package:cloud_music/features/playback/domain/audio_engine.dart';
import 'package:cloud_music/features/playback/domain/entities/playback_state.dart';
import 'package:cloud_music/features/playback/playback_di.dart';
import 'package:flutter_test/flutter_test.dart' hide EnginePhase;
import 'package:material_ui/material_ui.dart';

import 'app_harness.dart';
import 'tour.dart';

void main() {
  testWidgets('mất mạng: bài chưa tải bị mờ và báo lý do', (tester) async {
    final app = AppHarness(tester);
    await app.start();
    app.network.set(NetworkKind.none);
    await app.tap(find.text('Harbour Lights').last);
    await app.tap(find.text('Pilot Book'));
    expect(find.text(AppStrings.offlineTrack), findsOneWidget);
    expect(app.engine.loads, isEmpty);
    await app.stop();
  });

  testWidgets('kết nối server: báo lỗi, cảnh báo http, đóng lại được', (
    tester,
  ) async {
    final app = AppHarness(tester, isConnected: false);
    await app.start();
    await app.tap(find.text(AppStrings.connectServer));
    expect(find.text(AppStrings.connectTitle), findsOneWidget);
    await app.tap(find.text(AppStrings.connect));
    expect(find.text(AppStrings.fieldRequired), findsNWidgets(3));

    app.server.isReachable = false;
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'http://192.168.1.5:4533');
    await tester.enterText(fields.at(1), 'mira');
    await tester.enterText(fields.at(2), 'secret');
    await app.tap(find.text(AppStrings.connect));
    expect(find.text(AppStrings.insecureTitle), findsOneWidget);
    await app.tap(find.text(AppStrings.continueAnyway));
    expect(find.text(AppStrings.errorUnreachable), findsOneWidget);
    await shootScreen(tester, 'light/00-connect-error');
    await app.tap(find.byTooltip(AppStrings.back));
    expect(find.text(AppStrings.localEmptyTitle), findsOneWidget);
    await app.stop();
  });

  testWidgets('bàn phím đang mở, bấm tiếp ở ô tên thì sang ô mật khẩu', (
    tester,
  ) async {
    final app = AppHarness(tester, isConnected: false);
    await app.start();
    await app.tap(find.text(AppStrings.connectServer));
    final fields = find.byType(TextField);
    await app.tap(fields.at(1));
    // Bàn phím đẩy nút Connect lên ngang ô mật khẩu.
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await app.settleAll();
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await app.settleAll();
    final password = tester.widget<EditableText>(
      find.descendant(of: fields.at(2), matching: find.byType(EditableText)),
    );
    expect(password.focusNode.hasFocus, isTrue);
    await app.stop();
  });

  testWidgets('bàn phím mở: kết quả tìm kiếm xuống sát mép bàn phím', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.start(size: const Size(400, 711));
    await app.tap(find.byTooltip(AppStrings.shuffleAll));
    await app.tap(find.text(AppStrings.search).last);
    await tester.enterText(find.byType(TextField), 'harb');
    tester.view.viewInsets = FakeViewPadding(
      bottom: 300 * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await app.settleAll();
    final results = tester.getRect(find.byType(Scrollable).hitTestable().last);
    expect(results.bottom, closeTo(711 - 300, 1));
    await app.stop();
  });

  testWidgets('đóng menu của bài thì bàn phím không tự bật lại', (
    tester,
  ) async {
    final app = AppHarness(tester);
    await app.start();
    await app.tap(find.text(AppStrings.search).last);
    await app.tap(find.byType(TextField));
    await tester.enterText(find.byType(TextField), 'pilot');
    await tester.pump(const Duration(milliseconds: 200));
    await app.settleAll();
    expect(tester.testTextInput.isVisible, isTrue);
    await app.tap(find.byTooltip(AppStrings.more).first);
    await tester.tapAt(const Offset(200, 20));
    await app.settleAll();
    expect(find.text(AppStrings.playNext), findsNothing);
    expect(tester.testTextInput.isVisible, isFalse);
    await app.stop();
  });

  testWidgets('nút dừng và phát trên thanh nhỏ', (tester) async {
    final app = AppHarness(tester);
    await app.start();
    await app.tap(find.byTooltip(AppStrings.shuffleAll));
    PlayPhase phase() => app.container.read(playbackProvider).phase;
    expect(phase(), PlayPhase.playing);
    await app.tap(find.byTooltip(AppStrings.pause));
    expect(phase(), PlayPhase.paused);
    await app.tap(find.byTooltip(AppStrings.play));
    expect(phase(), PlayPhase.playing);
    await app.stop();
  });

  testWidgets('chờ mạng thì chuyển sang nghe nhạc đã tải được', (tester) async {
    final app = AppHarness(tester);
    await app.start();
    await app.tap(find.text('Slow Engine').last);
    await app.tap(find.text(AppStrings.download));
    await app.tap(find.byTooltip(AppStrings.back));
    await app.tap(find.text('Harbour Lights').last);
    await app.tap(find.text('Pilot Book'));
    app.server.isReachable = false;
    app.engine.fail();
    await app.settleAll();
    await app.tap(find.text('Pilot Book').last);
    await app.tap(find.text(AppStrings.playDownloaded));
    expect(app.container.read(playbackProvider).track!.artist, 'Juno Park');
    expect(app.engine.loads.last.source.scheme, 'file');
    await app.stop();
  });

  testWidgets('hết bài kế tiếp thì dòng dưới ảnh bìa biến mất', (tester) async {
    final app = AppHarness(tester);
    await app.start();
    await app.tap(find.text('Harbour Lights').last);
    await app.tap(find.text('Tidewater'));
    await app.tap(find.text('Tidewater').last);
    expect(find.bySemanticsLabel(AppStrings.nextSong('Low Bridge')), findsOne);
    await app.tap(find.byTooltip(AppStrings.next).last);
    expect(find.byIcon(Icons.lyrics_outlined), findsOne);
    expect(find.bySemanticsLabel(RegExp('^Next song: ')), findsNothing);
    await app.stop();
  });

  testWidgets('chạm một dòng lời thì tua tới đó', (tester) async {
    final app = AppHarness(tester);
    app.server.lyrics['0-3'] = Lyrics.synced(const [
      LyricLine('First', start: Duration(seconds: 5)),
      LyricLine('Second', start: Duration(seconds: 65)),
    ]);
    await app.start();
    await app.tap(find.text('Harbour Lights').last);
    await app.tap(find.text('Pilot Book'));
    app.engine.emit(
      EnginePhase.ready,
      position: const Duration(seconds: 6),
      duration: const Duration(seconds: 300),
    );
    await app.settleAll();
    await app.tap(find.text('Pilot Book').last);
    await app.tap(find.byTooltip(AppStrings.lyrics));
    await app.tap(find.text('Second'));
    expect(
      app.container.read(playbackPositionProvider).position,
      const Duration(seconds: 65),
    );
    await app.stop();
  });

  testWidgets('hàng đợi: Clear chỉ bỏ bài tự thêm', (tester) async {
    final app = AppHarness(tester);
    await app.start();
    await app.tap(find.text('Harbour Lights').last);
    await app.tap(find.text('Lanterns'));
    final player = app.container.read(playbackControllerProvider);
    final queue = app.container.read(playbackProvider).queue;
    await tester.runAsync(
      () => player.editQueue((q) => q.addLast([queue.tracks[3]])),
    );
    await app.settleAll();
    await app.tap(find.text('Lanterns').last);
    await app.tap(find.byTooltip(AppStrings.queue));
    expect(find.text(AppStrings.youAdded), findsOne);
    await app.tap(find.text(AppStrings.clear));
    expect(find.text(AppStrings.youAdded), findsNothing);
    expect(app.container.read(playbackProvider).queue.upcoming, hasLength(5));
    await app.stop();
  });
}
