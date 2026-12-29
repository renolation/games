import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/constants/app_routes.dart';
import '../core/constants/app_strings.dart';
import '../core/core_di.dart';
import '../core/widgets/game_stage.dart';
import '../core/widgets/route_watcher.dart';
import '../features/tutorial/presentation/tutorial_layer.dart';
import '../features/welfare/welfare_di.dart';
import 'app_router.dart';
import 'app_theme.dart';
import 'day_change.dart';

class TamQuocApp extends ConsumerStatefulWidget {
  const TamQuocApp({super.key});

  @override
  ConsumerState<TamQuocApp> createState() => _TamQuocAppState();
}

class _TamQuocAppState extends ConsumerState<TamQuocApp> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Hệ điều hành có thể tắt app bất cứ lúc nào sau khi app bị ẩn.
    _lifecycle = AppLifecycleListener(
      onHide: () {
        ref.read(onlineSessionProvider.notifier).stop();
        unawaited(ref.read(keyValueStoreProvider).flush());
      },
      // Hẹn giờ không chạy khi app ngủ, nên mở lại thì xem đã sang ngày chưa.
      onShow: () {
        ref.invalidate(todayProvider);
        ref.read(onlineSessionProvider.notifier).start();
      },
    );
    // Chờ màn đầu tiên hiện ra rồi mới tải, để mở app không bị chậm.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(ref.read(gameAudioProvider).load());
      ref.read(dayChangeProvider)();
      ref.read(onlineSessionProvider.notifier).start();
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(todayProvider, (_, _) => ref.read(dayChangeProvider)());
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      initialRoute: AppRoutes.opening,
      navigatorKey: ref.watch(navigatorKeyProvider),
      navigatorObservers: [ref.watch(routeWatcherProvider)],
      onGenerateRoute: onGenerateRoute,
      builder: (_, child) => GameStage(child: TutorialLayer(child: child!)),
    );
  }
}
