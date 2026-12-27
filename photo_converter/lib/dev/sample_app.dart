import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../app/app.dart';
import '../core/platform/platform_providers.dart';
import '../features/conversion/conversion_di.dart';
import '../features/limits/limits_di.dart';
import '../features/originals/originals_di.dart';
import '../features/picker/picker_di.dart';
import 'sample_panel.dart';
import 'sample_pictures.dart';
import 'sample_repositories.dart';
import 'sample_world.dart';

/// The whole app on a pretended phone. Only started by `main` with
/// `--dart-define=SAMPLE_DATA=true`, and never in a release build.
class SampleApp extends StatefulWidget {
  const SampleApp(this.preferences, {super.key});

  final SharedPreferences preferences;

  @override
  State<SampleApp> createState() => _SampleAppState();
}

class _SampleAppState extends State<SampleApp> {
  final _world = SampleWorld();
  final _pictures = SamplePictures();

  /// Changes to start over with an empty app.
  Key _run = UniqueKey();

  @override
  Widget build(BuildContext context) => ProviderScope(
    key: _run,
    overrides: [
      preferencesProvider.overrideWithValue(widget.preferences),
      thumbnailLoaderProvider.overrideWithValue(_pictures.load),
      linkOpenerProvider.overrideWithValue((_) async => false),
      photoPickerProvider.overrideWithValue(SamplePhotoPicker(_world)),
      photoConverterProvider.overrideWithValue(SampleConverter(_world)),
      backgroundWorkProvider.overrideWithValue(SampleBackgroundWork(_world)),
      outputActionsProvider.overrideWithValue(const SampleOutputActions()),
      originalsRepositoryProvider.overrideWithValue(SampleOriginals(_world)),
      rewardedAdsProvider.overrideWithValue(SampleAds(_world)),
      planStoreProvider.overrideWithValue(SamplePlanStore(_world)),
    ],
    child: PhotoConverterApp(
      builder: (context, child) => SamplePanel(
        world: _world,
        onReset: () async {
          await widget.preferences.clear();
          _world.trashed.clear();
          setState(() => _run = UniqueKey());
        },
        child: child!,
      ),
    ),
  );
}
