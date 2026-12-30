import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/account_strings.dart';
import 'package:tam_quoc/core/constants/app_routes.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/storage/key_value_store.dart';
import 'package:tam_quoc/core/widgets/game_button.dart';
import 'package:tam_quoc/core/widgets/route_watcher.dart';
import 'package:tam_quoc/features/account/account_controller.dart';
import 'package:tam_quoc/features/account/account_di.dart';
import 'package:tam_quoc/features/account/domain/entities/account_mode.dart';
import 'package:tam_quoc/features/account/presentation/sign_in_screen.dart';
import 'package:tam_quoc/features/profile/profile_di.dart';
import 'package:tam_quoc/features/story/presentation/opening_screen.dart';
import 'package:tam_quoc/features/story/presentation/prologue_screen.dart';

import '../../support/fakes.dart';

void main() {
  setUpAll(loadGameFonts);

  late MemoryStore store;
  setUp(() {
    store = MemoryStore();
    rootBundle.clear();
  });

  Future<ProviderContainer> start(
    WidgetTester tester, {
    AccountMode mode = AccountMode.test,
    bool isNewcomer = false,
  }) async {
    final overrides = (await tester.runAsync(
      () => testOverrides(store: store, isNewcomer: isNewcomer),
    ))!;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...overrides,
          accountModeProvider.overrideWithValue(mode),
          fakeServerDelayProvider.overrideWithValue(Duration.zero),
        ],
        child: const TamQuocApp(),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  }

  Future<void> tap(WidgetTester tester, String text) async {
    // Tên cửa sổ có thể trùng tên nút.
    final button = find.widgetWithText(GameButton, text);
    final target = (button.evaluate().isEmpty ? find.text(text) : button).last;
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  }

  Future<void> openAccount(WidgetTester tester, ProviderContainer game) async {
    game
        .read(navigatorKeyProvider)
        .currentState!
        .pushNamed(AppRoutes.settings)
        .ignore();
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(AppStrings.open).first);
    await tester.pumpAndSettle();
    expect(find.text(AccountStrings.syncRow), findsOneWidget);
  }

  testWidgets('không bật cờ thì mở game như cũ, không có Tài Khoản', (
    tester,
  ) async {
    final game = await start(tester, mode: AccountMode.off);
    expect(find.byType(OpeningScreen), findsOneWidget);
    expect(game.read(profileProvider).name, 'Thử');
    game
        .read(navigatorKeyProvider)
        .currentState!
        .pushNamed(AppRoutes.settings)
        .ignore();
    await tester.pumpAndSettle();
    expect(find.text(AccountStrings.account), findsNothing);
    expect(store.read('account.device'), isNull);
  });

  testWidgets('người mới bấm Chơi Ngay thì vào lời mở đầu', (tester) async {
    final game = await start(tester, isNewcomer: true);
    expect(find.byType(SignInScreen), findsOneWidget);
    await tap(tester, AccountStrings.playNow);
    expect(find.byType(PrologueScreen), findsOneWidget);
    // Server mới nhất đang mở.
    expect(game.read(accountProvider).playingId, 's3');
  });

  testWidgets('đi hết các màn, đăng xuất rồi xóa tài khoản', (tester) async {
    final game = await start(tester);
    await tap(tester, AccountStrings.enterGame);
    expect(game.read(routeWatcherProvider).isAtHome, isTrue);

    await openAccount(tester, game);
    await tap(tester, AccountStrings.sync);
    expect(game.read(accountProvider.notifier).lastSync, isNotNull);
    await tester.pumpAndSettle(const Duration(seconds: 3));

    await tap(tester, AccountStrings.signOut);
    expect(find.text(AccountStrings.signOutText), findsOneWidget);
    await tap(tester, AccountStrings.signOut);
    expect(find.byType(SignInScreen), findsOneWidget);

    await tap(tester, AccountStrings.enterGame);
    expect(game.read(profileProvider).name, 'Thử');
    await openAccount(tester, game);
    await tap(tester, AccountStrings.deleteAccount);
    await tap(tester, AccountStrings.stay);
    expect(game.read(accountProvider).device.active, isNotNull);
    await tap(tester, AccountStrings.deleteAccount);
    await tap(tester, AccountStrings.deleteNext);
    await tap(tester, AccountStrings.deleteNow);
    expect(find.byType(SignInScreen), findsOneWidget);
    expect(game.read(accountProvider).device.accounts, isEmpty);
    expect(find.text(AccountStrings.playNow), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('đổi server từ màn Tài Khoản', (tester) async {
    final game = await start(tester);
    await tap(tester, AccountStrings.enterGame);
    await openAccount(tester, game);
    await tap(tester, AccountStrings.switchServer);
    await tap(tester, 'S4 · Kinh Châu');
    await tap(tester, AccountStrings.enterServer);
    expect(find.text(AccountStrings.maintenance), findsOneWidget);
    expect(game.read(profileProvider).name, 'Thử');
    await tap(tester, 'S2 · Trường Bản');
    await tap(tester, AccountStrings.enterServer);
    expect(find.byType(PrologueScreen), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('đồng bộ gặp hai bản thì hỏi, chọn bản trên server', (
    tester,
  ) async {
    final game = await start(tester);
    await tap(tester, AccountStrings.enterGame);
    await openAccount(tester, game);
    await tap(tester, AccountStrings.sync);
    await game.read(accountProvider.notifier).playElsewhere();
    game
        .read(gameSaveProvider.notifier)
        .commit(
          (it) => it.update(profileSlice, (p) => p.copyWith(name: 'Trên máy')),
        );
    await tap(tester, AccountStrings.sync);
    expect(find.text(AccountStrings.clashText), findsOneWidget);
    await tap(tester, AccountStrings.onServer);
    await tap(tester, AccountStrings.useThis);
    expect(game.read(profileProvider).name, 'Thử');
    await tap(tester, AccountStrings.takeBack);
    expect(game.read(profileProvider).name, 'Trên máy');
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  for (final (name, size) in const [
    ('Android nhỏ', Size(360, 640)),
    ('iPhone', Size(390, 844)),
    ('tablet', Size(800, 1280)),
  ]) {
    testWidgets('chữ to không tràn trên $name', (tester) async {
      setScreen(tester, size);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final game = await start(tester);
      expect(tester.takeException(), isNull);
      await tap(tester, AccountStrings.enterGame);
      await game.read(accountProvider.notifier).sync();
      for (final route in [
        AppRoutes.account,
        AppRoutes.servers,
        AppRoutes.serverTests,
      ]) {
        game.read(navigatorKeyProvider).currentState!.pushNamed(route).ignore();
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: route);
      }
    });
  }
}
