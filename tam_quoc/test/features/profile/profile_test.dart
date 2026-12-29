import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_routes.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/settings/game_settings.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/profile/profile_di.dart';

import '../../support/fakes.dart';
import '../../support/town.dart';

void main() {
  late List<Override> overrides;

  setUpAll(loadGameFonts);

  setUp(() async {
    rootBundle.clear();
    overrides = await testOverrides();
  });

  group('luật', () {
    test('tùy chọn nhớ qua lần mở sau và không mất khi chơi lại', () {
      final game = ProviderContainer.test(overrides: overrides);
      expect(game.read(settingsProvider), {
        GameSetting.sound,
        GameSetting.music,
        GameSetting.film,
      });
      game.read(settingsProvider.notifier).toggle(GameSetting.sound);
      game.read(profileControllerProvider).startOver();
      final reopened = ProviderContainer.test(overrides: overrides);
      expect(reopened.read(settingsProvider), {
        GameSetting.music,
        GameSetting.film,
      });
    });

    test('mã sao lưu đưa tiến trình về đúng lúc chép', () {
      final game = ProviderContainer.test(overrides: overrides);
      clearStages(game, 7);
      final before = game.read(progressSummaryProvider);
      final wallet = game.read(walletProvider);
      final controller = game.read(profileControllerProvider);
      expect(controller.daysSinceBackup, isNull);
      final code = controller.backupCode();
      expect(controller.daysSinceBackup, 0);

      controller.startOver();
      expect(game.read(campaignProvider).normalCleared, 0);
      expect(game.read(profileProvider).name, isEmpty);

      // Ứng dụng ghi chú chèn xuống dòng giữa mã.
      final broken = '${code.substring(0, 60)}\n ${code.substring(60)}\n';
      final backup = controller.readBackup(broken)!;
      expect(backup.summary, before);
      controller.restore(backup);
      expect(game.read(progressSummaryProvider), before);
      expect(game.read(walletProvider), wallet);
    });

    test('mã thiếu chữ, sai chữ hay chữ lạ thì không nhận', () {
      final game = ProviderContainer.test(overrides: overrides);
      final controller = game.read(profileControllerProvider);
      final code = controller.backupCode();
      final middle = code.length ~/ 2;
      final swapped = code[middle] == 'A' ? 'B' : 'A';
      for (final wrong in [
        '',
        'xin chào',
        'TAMQUOC1..',
        code.substring(0, code.length - 12),
        code.replaceRange(middle, middle + 1, swapped),
      ]) {
        expect(controller.readBackup(wrong), isNull, reason: wrong);
      }
    });

    test('lên nhiều cấp một lúc thì nhận dồn, chỉ một lần', () {
      final game = ProviderContainer.test(overrides: overrides);
      final controller = game.read(profileControllerProvider);
      expect(controller.claimLevelUp(), isNull);
      // 100 + 125 điểm là tới cấp 3.
      game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) => draft.update(profileSlice, (p) => p.copyWith(exp: 225)),
          );
      final jade = game.read(walletProvider)[GameResource.jade];
      final up = controller.claimLevelUp()!;
      expect(up.level, 3);
      expect(up.reward.resources[GameResource.jade], 100);
      expect(up.reward.resources[GameResource.gold], 200 * (2 + 3));
      expect(game.read(walletProvider)[GameResource.jade], jade + 100);
      expect(controller.claimLevelUp(), isNull);
    });
  });

  group('màn hình', () {
    String? clipboard;

    Future<ProviderContainer> start(WidgetTester tester) async {
      clipboard = null;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            clipboard = (call.arguments as Map)['text'] as String;
          }
          return call.method == 'Clipboard.getData' && clipboard != null
              ? {'text': clipboard}
              : null;
        },
      );
      await tester.pumpWidget(
        ProviderScope(overrides: overrides, child: const TamQuocApp()),
      );
      await tester.pump();
      await tester.tap(find.text(AppStrings.tapToStart));
      await tester.pumpAndSettle();
      return ProviderScope.containerOf(tester.element(find.byType(TamQuocApp)));
    }

    Future<void> tap(WidgetTester tester, Finder target) async {
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    void open(WidgetTester tester, String route) =>
        tester.state<NavigatorState>(find.byType(Navigator)).pushNamed(route);

    testWidgets('đổi tên và ảnh từ thanh trên cùng', (tester) async {
      final game = await start(tester);
      await tap(tester, find.bySemanticsLabel(RegExp('Thông tin nhân vật')));
      await tap(tester, find.text(AppStrings.changeFace));
      await tester.enterText(find.byType(EditableText), 'Lan Anh');
      await tap(tester, find.bySemanticsLabel('Trương Phi').last);
      await tap(tester, find.text(AppStrings.save));
      expect(find.text('Lan Anh'), findsOneWidget);
      expect(game.read(profileProvider).faceId, 'truong_phi');
    });

    testWidgets('chép mã, chơi lại từ đầu, rồi dán mã để lấy lại', (
      tester,
    ) async {
      final game = await start(tester);
      final before = game.read(progressSummaryProvider);
      open(tester, AppRoutes.backup);
      await tester.pumpAndSettle();
      await tap(tester, find.text(AppStrings.pasteCode));
      expect(find.text(AppStrings.wrongCode), findsOneWidget);
      await tap(tester, find.text(AppStrings.copyCode));
      expect(find.text(AppStrings.daysAgo(0)), findsOneWidget);

      open(tester, AppRoutes.settings);
      await tester.pumpAndSettle();
      await tap(tester, find.text(AppStrings.erase));
      await tap(tester, find.text(AppStrings.keepIt));
      expect(game.read(progressSummaryProvider), before);
      await tap(tester, find.text(AppStrings.erase));
      await tap(tester, find.text(AppStrings.erase).last);
      expect(find.text(AppStrings.tapToStart), findsOneWidget);
      expect(game.read(rosterProvider).heroes.length, lessThan(before.heroes));

      open(tester, AppRoutes.backup);
      await tester.pumpAndSettle();
      await tap(tester, find.text(AppStrings.pasteCode));
      await tap(tester, find.text(AppStrings.restoreButton));
      expect(game.read(progressSummaryProvider), before);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
    });

    testWidgets('về màn chính thì báo lên cấp và phát quà', (tester) async {
      final game = await start(tester);
      game
          .read(gameSaveProvider.notifier)
          .commit(
            (draft) => draft.update(profileSlice, (p) => p.copyWith(exp: 100)),
          );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.lordLevelUp), findsOneWidget);
      await tap(tester, find.text(AppStrings.claim));
      expect(find.text(AppStrings.lordLevelUp), findsNothing);
    });
  });
}
