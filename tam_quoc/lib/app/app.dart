import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/audio/game_audio.dart';
import '../core/constants/app_routes.dart';
import '../core/constants/app_strings.dart';
import '../core/constants/store_strings.dart';
import '../core/core_di.dart';
import '../core/settings/game_settings.dart';
import '../core/widgets/game_stage.dart';
import '../core/widgets/game_tab_bar.dart';
import '../core/widgets/game_toast.dart';
import '../core/widgets/home_tab_bar.dart';
import '../core/widgets/route_watcher.dart';
import '../features/account/account_controller.dart';
import '../features/account/account_di.dart';
import '../features/account/presentation/widgets/save_clash_popup.dart';
import '../features/profile/presentation/widgets/lord_level_up.dart';
import '../features/profile/profile_di.dart';
import '../features/store/presentation/stage_offer.dart';
import '../features/store/store_controller.dart';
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
    ref.read(routeWatcherProvider).onChanged = _pickMusic;
    // Hệ điều hành có thể tắt app bất cứ lúc nào sau khi app bị ẩn.
    _lifecycle = AppLifecycleListener(
      onHide: () {
        ref.read(onlineSessionProvider.notifier).stop();
        unawaited(ref.read(keyValueStoreProvider).flush());
        if (ref.read(hasAccountsProvider)) unawaited(_syncOnHide());
      },
      // Hẹn giờ không chạy khi app ngủ, nên mở lại thì xem đã sang ngày chưa.
      onShow: () {
        ref.invalidate(todayProvider);
        ref.read(onlineSessionProvider.notifier).start();
        unawaited(_resumePurchases());
      },
    );
    // Chờ màn đầu tiên hiện ra rồi mới tải, để mở app không bị chậm.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final settings = ref.read(settingsProvider);
      ref.read(gameAudioProvider)
        ..setEffectsEnabled(enabled: settings.contains(GameSetting.sound))
        ..setMusicEnabled(enabled: settings.contains(GameSetting.music))
        ..load().ignore();
      ref.read(dayChangeProvider)();
      ref.read(onlineSessionProvider.notifier).start();
      unawaited(_resumePurchases());
    });
  }

  /// Nhạc trận giữ nguyên khi mở màn khác từ màn thua.
  void _pickMusic() => ref
      .read(gameAudioProvider)
      .playMusic(
        ref.read(routeWatcherProvider).isShowing(AppRoutes.battle)
            ? MusicTrack.battle
            : MusicTrack.town,
      );

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Việc đầu ngày ghi bản lưu nhiều lần, nên phải đợi Riverpod cập nhật xong
  /// lượt đang dở rồi mới chạy. Ghi xen vào giữa thì provider bị hỏng.
  void _startDay() => scheduleMicrotask(() {
    if (mounted) ref.read(dayChangeProvider)();
  });

  Future<void> _syncOnHide() async {
    await ref.read(accountProvider.notifier).sync(canPull: false);
    if (mounted) await ref.read(keyValueStoreProvider).flush();
  }

  /// Báo chúa công lên cấp khi về tới màn chính và không có gì khác để chỉ.
  void _celebrateLevel() {
    final navigator = ref.read(navigatorKeyProvider).currentState;
    if (navigator == null) return;
    // Phải chọn bản tiến độ trước, để quà không vào bản sắp bị thay.
    if (ref.read(hasAccountsProvider) &&
        ref.read(accountProvider).clash != null) {
      unawaited(askSaveClash(navigator.context, ref));
      return;
    }
    final up = ref.read(profileControllerProvider).claimLevelUp();
    if (up != null) {
      unawaited(showLordLevelUp(navigator.context, up));
    } else if (ref.read(homeTabProvider) == GameTab.city) {
      final chapter = ref.read(storeControllerProvider).takeInvite();
      if (chapter == null) return;
      unawaited(showStageOffer(navigator.context, ref, chapter));
    }
  }

  /// Lần mua dở từ trước, như tắt app lúc cửa hàng chưa trả lời, được trao ở
  /// đây. Người chơi không cần bấm gì, chỉ được báo là quà đã vào túi.
  Future<void> _resumePurchases() async {
    final reward = await ref.read(storeControllerProvider).resume();
    if (reward == null || !mounted) return;
    final overlay = ref.read(navigatorKeyProvider).currentState?.overlay;
    if (overlay == null || !overlay.mounted) return;
    showToastOn(overlay, StoreStrings.lateGift);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      settingsProvider.select((on) => on.contains(GameSetting.sound)),
      (_, isOn) => ref.read(gameAudioProvider).setEffectsEnabled(enabled: isOn),
    );
    ref.listen(
      settingsProvider.select((on) => on.contains(GameSetting.music)),
      (_, isOn) => ref.read(gameAudioProvider).setMusicEnabled(enabled: isOn),
    );
    // Mỗi nhân vật có giao dịch dở của riêng mình.
    ref.listen(saveScopeProvider, (_, scope) {
      if (scope != null) unawaited(_resumePurchases());
    });
    ref.listen(todayProvider, (_, _) => _startDay());
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      initialRoute: AppRoutes.opening,
      navigatorKey: ref.watch(navigatorKeyProvider),
      navigatorObservers: [ref.watch(routeWatcherProvider)],
      onGenerateRoute: onGenerateRoute,
      builder: (_, child) => GameStage(
        child: TutorialLayer(onQuietHome: _celebrateLevel, child: child!),
      ),
    );
  }
}
