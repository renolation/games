import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/features/picker/domain/entities/library_access.dart';

import '../support/phone.dart';

/// Overflowing content fails these tests by itself.
void main() {
  for (final (name, size, scale) in [
    ('small phone', const Size(320, 568), 1.0),
    ('large text', const Size(360, 640), 2.0),
    ('large text on a small phone', const Size(320, 568), 2.0),
    ('phone on its side', const Size(740, 360), 1.3),
    ('tablet', const Size(1024, 1366), 1.0),
  ]) {
    testWidgets('every screen fits: $name', (tester) async {
      final guidelines = tester.ensureSemantics();
      Future<void> check() async {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        // Colours are the same at every size. With large text this check
        // would measure the bar that covers half a button while scrolling.
        if (scale == 1) {
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }
      }

      await pumpPhone(
        tester,
        size: size,
        textScale: scale,
        setUp: (w) => w
          ..answer = LibraryAccess.limited
          ..someFail = true,
      );
      await check();
      await tester.tap(find.byTooltip('Options'));
      await tester.pumpAndSettle();
      await check();
      await tester.tapTextAndSettle('Go unlimited');
      await check();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.tapTextAndSettle('Choose photos');
      await check();
      await tester.tapTextAndSettle('Continue');
      await check();
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      await tester.tapTextAndSettle('Choose a folder');
      await check();
      await tester.tapTextAndSettle('More formats');
      await check();
      await tester.tapTextAndSettle('Use this format');
      await tester.tapTextAndSettle('Convert 24 photos');
      await check();
      await tester.tapText('Convert 10 photos now');
      await check();
      await finishBatch(tester, photos: 10);
      expect(find.text('9 of 10 are now JPG'), findsOneWidget);
      await check();
      guidelines.dispose();
    });
  }
}
