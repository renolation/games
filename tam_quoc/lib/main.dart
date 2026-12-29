import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/app.dart';
import 'app/boot.dart';
import 'app/font_licenses.dart';
import 'core/storage/shared_preferences_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final store = await SharedPreferencesStore.open();
  runApp(
    ProviderScope(
      overrides: await loadGame(rootBundle, store: store),
      child: const TamQuocApp(),
    ),
  );
}
