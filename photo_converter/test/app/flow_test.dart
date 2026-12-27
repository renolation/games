import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/features/limits/domain/services/rewarded_ads.dart';
import 'package:photo_converter/features/picker/domain/entities/library_access.dart';

import '../support/phone.dart';

void main() {
  Future<void> select24(WidgetTester tester) async {
    await tester.tapTextAndSettle('Choose photos');
    if (find.text('Allow access to your photos').evaluate().isNotEmpty) {
      await tester.tapTextAndSettle('Continue');
    }
    await tester.tapTextAndSettle('Select all');
    await tester.tapTextAndSettle('Continue with 24 photos');
  }

  testWidgets('from the first screen to a finished batch', (tester) async {
    final world = await pumpPhone(tester, stored: {'points': 30});
    expect(find.text('No batches yet'), findsOneWidget);
    await select24(tester);
    expect(find.text('and 12 more'), findsOneWidget);
    await tester.tapText('Convert 24 photos');
    expect(find.text('Converting'), findsOneWidget);
    expect(find.textContaining('You can leave the app'), findsOneWidget);
    await finishBatch(tester);
    expect(find.text('24 photos are now JPG'), findsOneWidget);
    expect(find.text('Names and dates kept.'), findsOneWidget);
    await tester.tapTextAndSettle('Move 24 HEIC originals to trash');
    expect(world.trashed, hasLength(24));
    expect(find.text('24 originals moved to trash'), findsOneWidget);
    await tester.tapTextAndSettle('Convert more');
    expect(find.text('24 photos to JPG'), findsOneWidget);
    expect(find.text('Today'), findsOneWidget);
    // 30 points, one for each photo.
    await select24AfterTrash(tester);
    expect(find.text('You have 6 points'), findsOneWidget);
  });

  testWidgets('shows why photos failed, and tries one again', (tester) async {
    await pumpPhone(
      tester,
      stored: {'points': 30},
      setUp: (w) => w.someFail = true,
    );
    await select24(tester);
    await tester.tapText('Convert 24 photos');
    await finishBatch(tester);
    expect(find.text('21 of 24 are now JPG'), findsOneWidget);
    expect(find.text('The file is damaged'), findsOneWidget);
    expect(find.text('Too large for this phone'), findsOneWidget);
    await tester.tapText('Try again');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('22 of 24 are now JPG'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  testWidgets('goes on after the storage was full', (tester) async {
    await pumpPhone(
      tester,
      stored: {'points': 30},
      setUp: (w) => w.storageFull = true,
    );
    await select24(tester);
    await tester.tapText('Convert 24 photos');
    await finishBatch(tester);
    expect(find.text('9 of 24 are now JPG'), findsOneWidget);
    expect(find.textContaining('out of space'), findsOneWidget);
    await tester.tapText('Convert the other 15');
    await finishBatch(tester);
    expect(find.text('24 photos are now JPG'), findsOneWidget);
  });

  testWidgets('keeps finished photos after Stop, and can go on', (
    tester,
  ) async {
    await pumpPhone(tester, stored: {'points': 30});
    await select24(tester);
    await tester.tapText('Convert 24 photos');
    await tester.pump(const Duration(milliseconds: 401));
    await tester.tapText('Stop');
    await tester.pump(const Duration(milliseconds: 401));
    await tester.pumpAndSettle();
    expect(find.textContaining('were not started'), findsOneWidget);
    expect(find.textContaining('of 24'), findsOneWidget);
    await tester.tapText(
      tester.widget<Text>(find.textContaining('Convert the other')).data!,
    );
    await finishBatch(tester);
    expect(find.text('24 photos are now JPG'), findsOneWidget);
  });

  testWidgets('back does not end a running batch', (tester) async {
    await pumpPhone(tester, stored: {'points': 30});
    await select24(tester);
    await tester.tapText('Convert 24 photos');
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Converting'), findsOneWidget);
    expect(find.textContaining('Tap Stop'), findsWidgets);
    await finishBatch(tester);
  });

  testWidgets('works without access', (tester) async {
    final world = await pumpPhone(
      tester,
      setUp: (w) => w.answer = LibraryAccess.denied,
    );
    await tester.tapTextAndSettle('Choose photos');
    await tester.tapTextAndSettle('Continue');
    expect(find.text('Open settings'), findsOneWidget);
    await tester.tapTextAndSettle('Pick without access');
    expect(find.text('5 photos'), findsOneWidget);
    // Up to five photos are free.
    await tester.tapText('Convert 5 photos');
    await finishBatch(tester, photos: 5);
    expect(find.text('5 photos are now JPG'), findsOneWidget);
    expect(world.access, LibraryAccess.denied);
  });

  testWidgets('offers more photos when only some are allowed', (tester) async {
    final world = await pumpPhone(
      tester,
      setUp: (w) => w.answer = LibraryAccess.limited,
    );
    await tester.tapTextAndSettle('Choose photos');
    await tester.tapTextAndSettle('Continue');
    expect(find.text('HEIC 7'), findsOneWidget);
    world.answer = LibraryAccess.full;
    await tester.tapTextAndSettle('Choose more');
    expect(find.text('HEIC 24'), findsOneWidget);
  });

  testWidgets('says when a format has no photos left', (tester) async {
    final world = await pumpPhone(
      tester,
      setUp: (w) => w.access = LibraryAccess.full,
    );
    await tester.tapTextAndSettle('Choose photos');
    await tester.tapTextAndSettle('GIF 1');
    world.trashed.add('sample:gif:0');
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('No GIF photos here now'), findsOneWidget);
  });

  testWidgets('points: ads, a free part and a plan', (tester) async {
    final world = await pumpPhone(tester);
    await select24(tester);
    await tester.tapTextAndSettle('Convert 24 photos');
    expect(find.text('You have 10 free points'), findsOneWidget);
    expect(find.textContaining('need 14 more points'), findsOneWidget);
    expect(find.text('Convert 10 photos now'), findsOneWidget);

    Future<void> ad() async {
      await tester.tapText('Watch one ad');
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
    }

    await ad();
    expect(find.text('You have 11 points'), findsOneWidget);
    world.adOutcome = AdOutcome.closedEarly;
    await ad();
    expect(find.text('You have 11 points'), findsOneWidget);
    expect(find.textContaining('closed too early'), findsOneWidget);
    world.adOutcome = AdOutcome.unavailable;
    await ad();
    expect(find.text('No ad available right now'), findsOneWidget);

    await tester.tapTextAndSettle('Go unlimited');
    expect(find.text(r'About $0.50 a month'), findsOneWidget);
    await tester.tapTextAndSettle('Monthly');
    expect(find.textContaining('renews by itself'), findsOneWidget);
    await tester.tapText(r'Subscribe for $1.99 a month');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Your plan is active'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tapText('Convert 24 photos now');
    await finishBatch(tester);
    expect(find.text('24 photos are now JPG'), findsOneWidget);
  });

  testWidgets('without points five photos of a batch are free', (tester) async {
    await pumpPhone(tester, stored: {'points': 0});
    await select24(tester);
    await tester.tapTextAndSettle('Convert 24 photos');
    expect(find.text('You have 0 points'), findsOneWidget);
    await tester.tapText('Convert 5 photos for free');
    await finishBatch(tester, photos: 5);
    expect(find.text('5 photos are now JPG'), findsOneWidget);
  });
}

/// The HEIC originals are gone, so TIFF from a folder are used.
Future<void> select24AfterTrash(WidgetTester tester) async {
  await tester.tapTextAndSettle('Choose a folder');
  await tester.tapTextAndSettle('Convert 24 photos');
}
