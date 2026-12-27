import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/analytics/analytics.dart';
import '../core/constants/app_routes.dart';
import '../core/constants/app_strings.dart';
import '../core/core_di.dart';
import '../features/ads/ads_di.dart';
import '../features/gameplay/presentation/providers/match_presence.dart';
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
  final _observers = Analytics.screenObservers();
  late final AppLifecycleListener _lifecycle;

  /// Lúc rời app gần nhất, để đo thời gian ở ngoài khi quay lại. Null khi vừa mở
  /// app lần đầu hoặc khi rời app là do một quảng cáo che lên, nên quay lại
  /// không hiện quảng cáo mở app.
  DateTime? _leftAppAt;

  @override
  void initState() {
    super.initState();
    // onPause/onResume là cặp ra–vào nền rõ ràng; `hidden` xuất hiện cả hai
    // chiều nên không dùng ở đây.
    _lifecycle = AppLifecycleListener(
      onPause: _onLeaveApp,
      onResume: _onReturnToApp,
    );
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
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _onLeaveApp() {
    // Rời app vì một quảng cáo che lên thì không tính, để quay lại không hiện
    // quảng cáo mở app chồng lên.
    if (ref.read(adStatusProvider).isShowing) {
      _leftAppAt = null;
      return;
    }
    _leftAppAt = ref.read(clockProvider)();
  }

  void _onReturnToApp() {
    final leftAt = _leftAppAt;
    _leftAppAt = null;
    if (leftAt == null) return; // Lần mở đầu tiên, hoặc quay lại sau quảng cáo.
    unawaited(
      ref
          .read(adCoordinatorProvider)
          .maybeShowAppOpen(
            onMenu: !ref.read(matchPresenceProvider).inMatch,
            awayFor: ref.read(clockProvider)().difference(leftAt),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      initialRoute: AppRoutes.home,
      navigatorObservers: _observers,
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
