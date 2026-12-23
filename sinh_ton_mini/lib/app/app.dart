import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_routes.dart';
import '../core/constants/app_strings.dart';
import '../features/ads/ads_di.dart';
import '../features/settings/presentation/providers/settings_notifier.dart';
import '../features/settings/settings_di.dart';
import 'app_router.dart';
import 'app_theme.dart';

class SurvivalApp extends ConsumerStatefulWidget {
  const SurvivalApp({super.key});

  @override
  ConsumerState<SurvivalApp> createState() => _SurvivalAppState();
}

class _SurvivalAppState extends ConsumerState<SurvivalApp> {
  @override
  void initState() {
    super.initState();
    // Chờ màn đầu tiên hiện ra rồi mới tải, để mở app không bị chậm và bảng xin
    // đồng ý có màn hình để hiện lên trên.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(adServiceProvider).start());
      unawaited(ref.read(gameAudioProvider).load());
    });
    ref.listenManual(
      _musicAllowedProvider,
      (_, allowed) =>
          ref.read(gameAudioProvider).setMusicPlaying(playing: allowed),
      fireImmediately: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      initialRoute: AppRoutes.home,
      onGenerateRoute: onGenerateRoute,
    );
  }
}

/// Nhạc im trong lúc quảng cáo che màn hình.
final _musicAllowedProvider = Provider<bool>(
  (ref) =>
      ref.watch(settingsProvider.select((settings) => settings.music)) &&
      !ref.watch(adStatusProvider.select((status) => status.isShowing)),
);
