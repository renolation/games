import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/game_audio.dart';
import '../../../ads/ads_di.dart';
import '../../../progression/progression_di.dart';
import '../../../settings/settings_di.dart';
import '../../domain/entities/run_state.dart';
import '../game/survival_game.dart';
import '../providers/match_presence.dart';
import '../providers/run_notifier.dart';
import '../widgets/hud_overlay.dart';
import '../widgets/level_cleared_overlay.dart';
import '../widgets/level_up_overlay.dart';
import '../widgets/map_cleared_overlay.dart';
import '../widgets/pause_overlay.dart';
import '../widgets/revive_overlay.dart';
import '../widgets/shop/shop_overlay.dart';

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  final _gameKey = GlobalKey<RiverpodAwareGameWidgetState<SurvivalGame>>();
  late final SurvivalGame _game;
  late final AppLifecycleListener _lifecycle;
  // Giữ sẵn để dùng trong dispose, nơi không được chạm `ref`.
  late final MatchPresence _presence;

  @override
  void initState() {
    super.initState();
    _presence = ref.read(matchPresenceProvider);
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;
    _game = SurvivalGame(
      skin: ref.read(progressRepositoryProvider).current.skin,
      safeArea: view == null
          ? EdgeInsets.zero
          : EdgeInsets.fromViewPadding(view.viewPadding, view.devicePixelRatio),
    );
    // onHide chỉ báo lúc rời app. Trạng thái `hidden` còn xuất hiện cả khi quay
    // lại, nên nghe thẳng trạng thái sẽ tạm dừng nhầm sau khi quảng cáo đóng.
    _lifecycle = AppLifecycleListener(onHide: _pauseWhenLeaving);
    // Báo cho quảng cáo mở app biết đang trong trận để nó không chen vào.
    _presence.inMatch = true;
  }

  @override
  void dispose() {
    _presence.inMatch = false;
    _lifecycle.dispose();
    super.dispose();
  }

  /// Rời app giữa đợt thì khi quay lại gặp màn Tạm dừng. Quảng cáo và bảng xin
  /// đồng ý cũng có thể che app, nhưng khi đó phải trở lại đúng trạng thái cũ.
  void _pauseWhenLeaving() {
    if (ref.read(adStatusProvider).isShowing) return;
    ref.read(runProvider.notifier).pause();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(runProvider.select((run) => (run.phase, run.wave)), (
      before,
      now,
    ) {
      final (phase, wave) = now;
      final previous = before?.$1;
      if (phase == RunPhase.playing && before?.$2 != wave) {
        _game.startWave();
      }
      if (previous == RunPhase.reviving && phase == RunPhase.playing) {
        _game.revivePlayer();
      }
      _game.showPhase(phase);
      if (phase != previous) _playPhaseSound(phase);
    });
    ref.listen(
      adStatusProvider.select((status) => status.isShowing),
      (_, isShowing) => _game.setCoveredByAd(covered: isShowing),
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onSystemBack();
      },
      child: Scaffold(
        body: RiverpodAwareGameWidget<SurvivalGame>(
          key: _gameKey,
          game: _game,
          initialActiveOverlays: [RunPhase.playing.name],
          overlayBuilderMap: {
            RunPhase.playing.name: (_, game) => HudOverlay(game: game),
            RunPhase.levelCleared.name: (_, _) => const LevelClearedOverlay(),
            RunPhase.levelUp.name: (_, _) => const LevelUpOverlay(),
            RunPhase.shop.name: (_, _) => const ShopOverlay(),
            RunPhase.paused.name: (_, _) => const PauseOverlay(),
            RunPhase.reviving.name: (_, _) => const ReviveOverlay(),
            RunPhase.finished.name: (_, _) => const FinishedOverlay(),
          },
        ),
      ),
    );
  }

  void _playPhaseSound(RunPhase phase) {
    final feedback = ref.read(gameFeedbackProvider);
    final run = ref.read(runProvider);
    switch (phase) {
      case RunPhase.levelCleared:
        feedback.play(SoundEffect.levelUp);
      case RunPhase.levelUp:
        feedback.play(SoundEffect.levelUp);
      case RunPhase.reviving:
        feedback.play(SoundEffect.defeat);
      case RunPhase.finished when run.ending == RunEnding.won:
        feedback.play(SoundEffect.victory);
      // Gục ngã thì tiếng thua đã phát ở màn hồi sinh.
      case RunPhase.finished when run.ending == RunEnding.timeUp:
        feedback.play(SoundEffect.defeat);
      case RunPhase.playing ||
          RunPhase.shop ||
          RunPhase.paused ||
          RunPhase.finished:
        break;
    }
  }

  /// Nút back của Android không được làm mất ván đang dở.
  void _onSystemBack() {
    final notifier = ref.read(runProvider.notifier);
    switch (ref.read(runProvider).phase) {
      case RunPhase.playing:
        notifier.pause();
      case RunPhase.paused:
        notifier.resume();
      case RunPhase.finished:
        Navigator.of(context).pop();
      case RunPhase.levelCleared:
      case RunPhase.levelUp:
      case RunPhase.shop:
      case RunPhase.reviving:
        break;
    }
  }
}
