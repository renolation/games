import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/analytics/analytics.dart';
import 'core/platform/platform_providers.dart';
import 'dev/sample_app.dart';
import 'features/conversion/conversion_di.dart';
import 'features/limits/limits_di.dart';

/// Replaces the phone with sample photos, to look at the screens without an
/// Android phone. A constant that is always false in release builds, so the
/// compiler leaves everything in `dev/` out of them.
const _sampleData =
    bool.fromEnvironment('SAMPLE_DATA') &&
    !bool.fromEnvironment('dart.vm.product');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'Archivo',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final preferences = await SharedPreferences.getInstance();
  if (_sampleData) {
    runApp(SampleApp(preferences));
    return;
  }
  unawaited(Analytics.start());
  final container = ProviderContainer(
    overrides: [preferencesProvider.overrideWithValue(preferences)],
  );
  // What a batch left unfinished when the app was closed.
  container.read(photoConverterProvider).cleanUp().ignore();
  unawaited(container.read(planProvider.notifier).refresh());
  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const PhotoConverterApp(),
    ),
  );
}
