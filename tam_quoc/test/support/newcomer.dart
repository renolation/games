import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/profile/profile_di.dart';
import 'package:tam_quoc/features/tutorial/presentation/widgets/coach_overlay.dart';

/// Người mới bấm từng nút, chạy được cả trong widget test lẫn trên máy.
class Newcomer {
  Newcomer(this.tester);

  final WidgetTester tester;

  /// Các chỗ ngón tay đã chỉ, theo thứ tự.
  final spots = <String>[];

  ProviderContainer get game =>
      ProviderScope.containerOf(tester.element(find.byType(TamQuocApp)));

  CoachOverlay get overlay => tester.widget(find.byType(CoachOverlay));

  bool get isCoached => find.byType(CoachOverlay).evaluate().isNotEmpty;

  Future<void> wait([int frames = 12]) async {
    for (var i = 0; i < frames; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Từ màn mở game tới lúc vào thành.
  Future<void> enterCity() async {
    await tester.pump();
    await tester.tap(find.text(AppStrings.tapToStart));
    await wait();
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.text(AppStrings.next));
      await wait();
    }
    await tester.tap(find.text(AppStrings.naming));
    await wait();
    await tester.enterText(find.byType(TextField), 'A');
    await tester.pump();
    await tester.tap(find.text(AppStrings.enterCity));
    expect(game.read(profileProvider).name, isEmpty);
    await tester.enterText(find.byType(TextField), 'Lạc Long');
    await tester.pump();
    await tester.tap(find.text(AppStrings.enterCity));
    await wait(40);
  }

  /// Chơi tới khi [isDone]: có ngón tay thì chạm theo, hoặc bấm Bỏ qua nếu
  /// [skipsGuide]; không có thì bấm nút người chơi tự thấy.
  Future<void> play({
    required bool Function() isDone,
    bool skipsGuide = false,
    int maxSteps = 1500,
  }) async {
    var idle = 0;
    for (var i = 0; i < maxSteps && !isDone(); i++) {
      expect(tester.takeException(), isNull, reason: '$spots');
      if (isCoached) {
        idle = 0;
        spots.add(overlay.step.spot);
        final skip = find.text(AppStrings.skip).hitTestable();
        if (skipsGuide && skip.evaluate().isNotEmpty) {
          await tester.tap(skip.last);
        } else {
          await tester.tapAt(
            tester.getCenter(find.byKey(CoachOverlay.holeKey)),
          );
        }
        await wait(8);
        continue;
      }
      final back = find.bySemanticsLabel(AppStrings.back).hitTestable();
      final next = [
        AppStrings.claim,
        AppStrings.keep,
        AppStrings.goSee,
        AppStrings.done,
        AppStrings.battleSkip,
        AppStrings.battleLeave,
        AppStrings.leaveTower,
        AppStrings.leaveArena,
        if (back.evaluate().isEmpty) AppStrings.challengeButton,
        // Trên bản đồ thì đợi xem có mục mới không rồi mới đánh trống.
        if (idle > 4 && back.evaluate().isEmpty) AppStrings.challenge,
        if (idle > 8) AppStrings.tabCampaign,
      ].map(find.text).where((f) => f.hitTestable().evaluate().isNotEmpty);
      if (next.isNotEmpty) {
        idle = 0;
        await tester.tap(next.first.hitTestable().last);
      } else if (idle > 8 && back.evaluate().isNotEmpty) {
        idle = 0;
        await tester.tap(back.last);
      } else if (idle++ > 25) {
        fail('Kẹt sau $spots: $visibleTexts');
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await wait(6);
    }
    expect(
      isDone(),
      isTrue,
      reason:
          'qua ${game.read(campaignProvider).normalCleared} ải, $spots, '
          '$visibleTexts',
    );
  }

  List<String?> get visibleTexts => [
    for (final element in find.byType(Text).evaluate())
      (element.widget as Text).data,
  ];
}
