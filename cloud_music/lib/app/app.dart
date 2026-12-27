import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/analytics/analytics.dart';
import '../core/constants/app_routes.dart';
import '../core/constants/app_strings.dart';
import '../features/library/library_di.dart';
import '../features/local_music/local_music_di.dart';
import '../features/playback/domain/entities/playback_state.dart';
import '../features/playback/playback_di.dart';
import '../features/settings/domain/app_settings.dart';
import '../features/settings/settings_di.dart';
import '../features/sound/sound_di.dart';
import 'app_router.dart';
import 'app_theme.dart';

class MusicApp extends ConsumerStatefulWidget {
  const MusicApp({super.key});

  @override
  ConsumerState<MusicApp> createState() => _MusicAppState();
}

class _MusicAppState extends ConsumerState<MusicApp> {
  static final _light = buildAppTheme(Brightness.light);
  static final _dark = buildAppTheme(Brightness.dark);

  final _messenger = GlobalKey<ScaffoldMessengerState>();
  StreamSubscription<PlaybackNotice>? _notices;
  final _observers = Analytics.screenObservers();
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _notices = ref
        .read(playbackControllerProvider)
        .notices
        .listen(
          (notice) => _messenger.currentState?.showSnackBar(
            SnackBar(
              content: Text(switch (notice) {
                TrackSkipped(:final track) => AppStrings.skippedTrack(
                  track.title,
                ),
                DsdSkipped() => AppStrings.dsdNotSupported,
                PlaybackGaveUp() => AppStrings.tooManyErrors,
              }),
            ),
          ),
        );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(syncStatusProvider.notifier).syncStale();
      unawaited(ref.read(localMusicProvider.notifier).start());
    });
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(ref.read(localMusicProvider.notifier).resume()),
    );
  }

  @override
  void dispose() {
    unawaited(_notices?.cancel());
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(settingsProvider.select((s) => s.theme));
    ref.listen(highResolutionRefusedProvider, (_, refusal) {
      if (!refusal.hasValue) return;
      ref.read(soundProvider.notifier).setHighResolution(enabled: false);
      _messenger.currentState?.showSnackBar(
        const SnackBar(content: Text(AppStrings.highResolutionRefused)),
      );
    });
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _messenger,
      theme: _light,
      darkTheme: _dark,
      themeMode: switch (theme) {
        AppThemeMode.light => ThemeMode.light,
        AppThemeMode.dark => ThemeMode.dark,
        AppThemeMode.system => ThemeMode.system,
      },
      initialRoute: AppRoutes.shell,
      navigatorObservers: _observers,
      onGenerateRoute: onGenerateRootRoute,
    );
  }
}
