import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:photo_converter/app/app.dart';
import 'package:photo_converter/core/platform/platform_providers.dart';
import 'package:photo_converter/dev/sample_repositories.dart';
import 'package:photo_converter/dev/sample_world.dart';
import 'package:photo_converter/features/conversion/conversion_di.dart';
import 'package:photo_converter/features/limits/limits_di.dart';
import 'package:photo_converter/features/originals/originals_di.dart';
import 'package:photo_converter/features/picker/picker_di.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The whole app on a pretended phone, without the panel of the sample mode.
Future<SampleWorld> pumpPhone(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  double textScale = 1,
  Map<String, Object> stored = const {},
  void Function(SampleWorld world)? setUp,
  ThumbnailLoader? thumbnails,
  Widget Function(Widget app)? wrap,
}) async {
  SharedPreferences.setMockInitialValues(stored);
  final preferences = await SharedPreferences.getInstance();
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final world = SampleWorld();
  setUp?.call(world);
  const app = PhotoConverterApp();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        preferencesProvider.overrideWithValue(preferences),
        thumbnailLoaderProvider.overrideWithValue(
          thumbnails ?? (_, _) async => null,
        ),
        linkOpenerProvider.overrideWithValue((_) async => false),
        photoPickerProvider.overrideWithValue(SamplePhotoPicker(world)),
        photoConverterProvider.overrideWithValue(SampleConverter(world)),
        backgroundWorkProvider.overrideWithValue(SampleBackgroundWork(world)),
        outputActionsProvider.overrideWithValue(const SampleOutputActions()),
        originalsRepositoryProvider.overrideWithValue(SampleOriginals(world)),
        rewardedAdsProvider.overrideWithValue(SampleAds(world)),
        planStoreProvider.overrideWithValue(SamplePlanStore(world)),
      ],
      child: wrap?.call(app) ?? app,
    ),
  );
  await tester.pumpAndSettle();
  return world;
}

extension Steps on WidgetTester {
  /// Scrolls to a text when needed, then taps it.
  Future<void> tapText(String text) async {
    final target = find.text(text).hitTestable();
    if (target.evaluate().isEmpty) {
      await scrollUntilVisible(
        find.text(text),
        120,
        scrollable: find
            .descendant(
              of: find.byType(CustomScrollView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await pumpAndSettle();
    }
    await tap(find.text(text).hitTestable().first);
    await pump();
    await pump(const Duration(milliseconds: 400));
  }

  Future<void> tapTextAndSettle(String text) async {
    await tapText(text);
    await pumpAndSettle();
  }
}

/// Lets a batch of [photos] pretended photos finish.
Future<void> finishBatch(WidgetTester tester, {int photos = 24}) async {
  for (var i = 0; i <= photos; i++) {
    await tester.pump(const Duration(milliseconds: 401));
  }
  await tester.pumpAndSettle();
}
