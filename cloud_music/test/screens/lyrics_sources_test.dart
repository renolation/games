import 'dart:convert';

import 'package:cloud_music/core/constants/app_strings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';
import 'app_harness.dart';
import 'tour.dart';

void main() {
  void tour(
    String label, {
    String theme = 'light',
    Size size = const Size(390, 844),
    double text = 1,
  }) {
    testWidgets('nơi tìm lời: $label', (tester) async {
      final requests = <Uri>[];
      final app = AppHarness(
        tester,
        theme: theme,
        isConnected: false,
        device: FakeDevice(
          files: [
            localSong('1', title: 'Pilot Book', no: 1),
            localSong('2', title: 'Tidewater', no: 2),
          ],
        ),
        web: (request) async {
          requests.add(request.url);
          return request.url.queryParameters['track_name'] == 'Pilot Book'
              ? http.Response(jsonEncode({'plainLyrics': 'Found online'}), 200)
              : http.Response('{}', 404);
        },
      );
      Future<void> tap(Finder finder) async {
        await tester.ensureVisible(finder);
        await app.tap(finder);
      }

      // Nút quay lại cuộn theo trang, nên về đầu trang trước.
      Future<void> back() async {
        await tester.drag(find.byType(ListView).last, const Offset(0, 900));
        await app.settleAll();
        await app.tap(find.byTooltip(AppStrings.back));
      }

      Future<void> shoot(String name) =>
          shootScreen(tester, 'lyrics-$label/$name');

      await app.start(size: size, text: text);
      await tap(find.text(AppStrings.songs));
      await tap(find.text('Pilot Book').last);
      await tap(find.text('Pilot Book').last);
      await tap(find.byTooltip(AppStrings.lyrics));
      expect(find.text(AppStrings.noLyricsBodyLocal), findsOneWidget);
      await shoot('01-none');

      await tap(find.text(AppStrings.whereToLook));
      expect(find.text(AppStrings.lyricsOnlineOff), findsOneWidget);
      await shoot('02-sources');
      expect(requests, isEmpty);

      await tap(find.text(AppStrings.lyricsOnline));
      expect(find.text(AppStrings.lyricsOnlineOn), findsOneWidget);
      await shoot('03-online');
      await back();
      expect(find.text('Found online'), findsOneWidget);
      expect(requests, hasLength(1));

      await tap(find.byTooltip(AppStrings.next));
      expect(
        find.text(
          '${AppStrings.noLyricsBodyLocal} ${AppStrings.noLyricsBodyOnline}',
        ),
        findsOneWidget,
      );
      await shoot('04-none-online');

      // Tắt đi thì lời đã lấy cũng không hiện, và không hỏi thêm lần nào.
      await tap(find.text(AppStrings.whereToLook));
      await tap(find.text(AppStrings.lyricsOnline));
      await back();
      await tap(find.byTooltip(AppStrings.previous));
      expect(find.text('Found online'), findsNothing);
      expect(requests, hasLength(2));
      await app.stop();
    });
  }

  testWidgets('Android 10: công tắc .lrc bị khóa và nói lý do', (tester) async {
    final app = AppHarness(
      tester,
      device: FakeDevice()..canReadSidecars = false,
    );
    await app.start();
    await app.tap(find.text(AppStrings.sources).last);
    await app.tap(find.byTooltip(AppStrings.settings));
    await tester.ensureVisible(find.text(AppStrings.lyrics));
    await app.tap(find.text(AppStrings.lyrics));
    expect(find.text(AppStrings.lyricsSidecarBlocked), findsOneWidget);
    final row = find.widgetWithText(SwitchListTile, AppStrings.lyricsSidecar);
    expect(tester.widget<SwitchListTile>(row).onChanged, isNull);
    await app.stop();
  });

  tour('light');
  tour('dark', theme: 'dark');
  tour('small', size: const Size(360, 640), text: 1.3);
}
