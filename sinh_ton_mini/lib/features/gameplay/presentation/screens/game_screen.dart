import 'package:flame_riverpod/flame_riverpod.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/audio/game_audio.dart';
import '../../../ads/ads_di.dart';
import '../../../progression/progression_di.dart';
import '../../../settings/settings_di.dart';
import '../../domain/entities/run_state.dart';
import '../game/survival_game.dart';
import '../providers/run_notifier.dart';
import '../widgets/hud_overlay.dart';
import '../widgets/pause_overlay.dart';
import '../widgets/result_overlay.dart';
import '../widgets/revive_overlay.dart';
import '../widgets/upgrade_overlay.dart';

class GameScreen extends ConsumerStatefulWidget {
  const GameScreen({super.key});

  @override
  ConsumerState<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends ConsumerState<GameScreen> {
  final _gameKey = GlobalKey<RiverpodAwareGameWidgetState<SurvivalGame>>();
  late final SurvivalGame _game;

  @override
  void initState() {
    super.initState();
    final view = WidgetsBinding.instance.platformDispatcher.implicitView;
    _game = SurvivalGame(
      skin: ref.read(progressRepositoryProvider).current.skin,
      safeArea: view == null
          ? EdgeInsets.zero
          : EdgeInsets.fromViewPadding(view.viewPadding, view.devicePixelRatio),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(runProvider.select((run) => run.phase), (previous, phase) {
      // Từ kết quả quay lại chơi chỉ có thể là "Chơi lại".
      if (previous == RunPhase.finished) _game.startRun();
      if (previous == RunPhase.reviving && phase == RunPhase.playing) {
        _game.revivePlayer();
      }
      _game.showPhase(phase);
      _playPhaseSound(phase);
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
            RunPhase.playing.name: (_, _) => const HudOverlay(),
            RunPhase.choosingUpgrade.name: (_, _) => const UpgradeOverlay(),
            RunPhase.paused.name: (_, _) => const PauseOverlay(),
            RunPhase.reviving.name: (_, _) => const ReviveOverlay(),
            RunPhase.finished.name: (_, _) => const ResultOverlay(),
          },
        ),
      ),
    );
  }

  void _playPhaseSound(RunPhase phase) {
    final feedback = ref.read(gameFeedbackProvider);
    final run = ref.read(runProvider);
    switch (phase) {
      case RunPhase.choosingUpgrade:
        feedback.play(SoundEffect.levelUp);
      case RunPhase.reviving:
        feedback.play(SoundEffect.defeat);
      case RunPhase.finished when run.secondsLeft == 0:
        feedback.play(SoundEffect.victory);
      // Lần gục thứ hai bỏ qua màn hồi sinh nên phải phát ở đây.
      case RunPhase.finished when run.hp == 0 && run.reviveUsed:
        feedback.play(SoundEffect.defeat);
      case RunPhase.playing || RunPhase.paused || RunPhase.finished:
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
      case RunPhase.choosingUpgrade:
      case RunPhase.reviving:
        break;
    }
  }
}
