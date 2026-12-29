import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tam_quoc/core/audio/game_audio.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/widgets/game_button.dart';
import 'package:tam_quoc/core/widgets/game_popup.dart';
import 'package:tam_quoc/core/widgets/game_stage.dart';
import 'package:tam_quoc/core/widgets/game_tab_bar.dart';
import 'package:tam_quoc/core/widgets/game_toast.dart';
import 'package:tam_quoc/core/widgets/ink_progress_bar.dart';

import '../support/fakes.dart';

void main() {
  setUpAll(loadGameFonts);

  late FakeAudio audio;
  setUp(() => audio = FakeAudio());

  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    ProviderScope(
      overrides: widgetOverrides(audio: audio),
      child: MaterialApp(
        builder: (_, child) => GameStage(child: child!),
        home: Scaffold(body: Center(child: child)),
      ),
    ),
  );

  group('GameStage', () {
    Future<Size> stageOn(WidgetTester tester, Size screen) async {
      setScreen(tester, screen);
      late Size size;
      await pump(
        tester,
        Builder(
          builder: (context) {
            size = MediaQuery.sizeOf(context);
            return const SizedBox.shrink();
          },
        ),
      );
      return size;
    }

    testWidgets('luôn rộng 390, cao theo máy', (tester) async {
      expect(await stageOn(tester, const Size(390, 844)), const Size(390, 844));
      expect(
        await stageOn(tester, const Size(780, 1688)),
        const Size(390, 844),
      );
      final long = await stageOn(tester, const Size(360, 800));
      expect(long.width, 390);
      expect(long.height, closeTo(866.7, 0.1));
    });

    testWidgets('máy thấp và tablet thì giữ chiều cao tối thiểu', (
      tester,
    ) async {
      expect(await stageOn(tester, const Size(360, 640)), const Size(390, 720));
      expect(
        await stageOn(tester, const Size(768, 1024)),
        const Size(390, 720),
      );
    });
  });

  group('GameButton', () {
    testWidgets('bấm thì chạy và có tiếng', (tester) async {
      var taps = 0;
      await pump(tester, GameButton('Nhận', onPressed: () => taps++));
      await tester.tap(find.text('Nhận'));
      await tester.pumpAndSettle();
      expect(taps, 1);
      expect(audio.played, [SoundEffect.tap]);
    });

    testWidgets('nút tắt thì im lặng', (tester) async {
      await pump(tester, const GameButton('Nhận', onPressed: null));
      await tester.tap(find.text('Nhận'));
      await tester.pumpAndSettle();
      expect(audio.played, isEmpty);
    });

    testWidgets('trình đọc màn hình thấy là nút và bấm được', (tester) async {
      final handle = tester.ensureSemantics();
      var taps = 0;
      await pump(tester, GameButton('Nhận', onPressed: () => taps++));
      expect(
        tester.getSemantics(find.byType(GameButton)),
        isSemantics(
          label: 'Nhận',
          isButton: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      tester.semantics.tap(find.semantics.byLabel('Nhận'));
      expect(taps, 1);
      handle.dispose();
    });

    testWidgets('đủ to để bấm', (tester) async {
      await pump(tester, GameButton('Ừ', isSmall: true, onPressed: () {}));
      final size = tester.getSize(find.byType(GameButton));
      expect(size.height, greaterThanOrEqualTo(44));
      expect(size.width, greaterThanOrEqualTo(44));
    });
  });

  testWidgets('thanh dưới báo khu được chọn', (tester) async {
    GameTab? picked;
    await pump(
      tester,
      GameTabBar(
        current: GameTab.city,
        news: const {GameTab.heroes},
        onSelected: (tab) => picked = tab,
      ),
    );
    await tester.tap(find.text(AppStrings.tabHeroes));
    await tester.pumpAndSettle();
    expect(picked, GameTab.heroes);
  });

  testWidgets('cửa sổ trả kết quả của nút, đóng thì trả null', (tester) async {
    final results = <String?>[];
    await pump(
      tester,
      Builder(
        builder: (context) => GameButton(
          'Mở',
          onPressed: () async => results.add(
            await showGamePopup<String>(
              context,
              title: 'Xác nhận',
              builder: (_) => const Text('Chắc chưa?'),
              actions: (context) => [
                GameButton(
                  'Chắc',
                  onPressed: () => Navigator.pop(context, 'yes'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mở'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chắc'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mở'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(AppStrings.close).last);
    await tester.pumpAndSettle();
    expect(results, ['yes', null]);
  });

  testWidgets('cửa sổ dài thì cuộn, nút vẫn thấy', (tester) async {
    setScreen(tester, const Size(360, 640));
    await pump(
      tester,
      GamePopup(
        title: 'Danh sách rất dài',
        actions: [GameButton('Xong', onPressed: () {})],
        child: Column(children: [for (var i = 0; i < 60; i++) Text('Dòng $i')]),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Xong').hitTestable(), findsOneWidget);
  });

  testWidgets('thông báo mới thay thông báo cũ', (tester) async {
    late BuildContext context;
    await pump(
      tester,
      Builder(
        builder: (c) {
          context = c;
          return const SizedBox.shrink();
        },
      ),
    );
    showGameToast(context, 'một');
    await tester.pump(const Duration(milliseconds: 300));
    showGameToast(context, 'hai');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('một'), findsNothing);
    expect(find.text('hai'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('hai'), findsNothing);
  });

  testWidgets('rời màn khi thông báo còn hiện thì không lỗi', (tester) async {
    late BuildContext context;
    await pump(
      tester,
      Builder(
        builder: (c) {
          context = c;
          return const SizedBox.shrink();
        },
      ),
    );
    showGameToast(context, 'một');
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  testWidgets('thanh tiến độ nhận cả số ngoài khoảng', (tester) async {
    await pump(
      tester,
      const Column(children: [InkProgressBar(-1), InkProgressBar(3)]),
    );
    expect(tester.takeException(), isNull);
  });
}
