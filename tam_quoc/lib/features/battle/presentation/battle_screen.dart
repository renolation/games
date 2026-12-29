import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/core_di.dart';
import '../../../core/debug/frame_meter.dart';
import '../../../core/settings/game_settings.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../domain/entities/battle_mission.dart';
import '../domain/entities/battle_report.dart';
import '../domain/services/battle_engine.dart';
import 'game/battle_art.dart';
import 'game/battle_game.dart';
import 'widgets/battle_hud_bars.dart';
import 'widgets/battle_result.dart';

/// Màn trận đấu: tính trận, nạp hình, diễn lại, rồi báo kết quả.
class BattleScreen extends ConsumerStatefulWidget {
  const BattleScreen(this.mission, {super.key});

  final BattleMission mission;

  @override
  ConsumerState<BattleScreen> createState() => _BattleScreenState();
}

class _BattleScreenState extends ConsumerState<BattleScreen> {
  late BattleMission _mission = widget.mission;
  BattleArt? _art;
  BattleGame? _game;
  BattleOutcome? _outcome;
  bool _hasStarted = false;
  bool _hasFailed = false;
  int _speed = 1;
  final _meter = FrameMeter('battle');

  @override
  void initState() {
    super.initState();
    _meter.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasStarted) return;
    _hasStarted = true;
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    final mission = _mission;
    try {
      final report = BattleEngine.run(
        allies: mission.ally.members,
        enemies: mission.enemy.members,
        seed: mission.seed ?? ref.read(randomProvider).nextInt(0x7FFFFFFF),
        rules: mission.rules,
      );
      final art = await BattleArt.load(
        DefaultAssetBundle.of(context),
        ref.read(heroArtProvider),
        report.units.map((unit) => unit.member.hero),
      );
      if (!mounted || mission != _mission) {
        art.dispose();
        return;
      }
      _releaseArt();
      _art = art;
      setState(() => _game = _buildGame(mission, report, art));
    } on Object catch (error) {
      debugPrint('Battle unavailable: $error');
      if (mounted) setState(() => _hasFailed = true);
    }
  }

  BattleGame _buildGame(
    BattleMission mission,
    BattleReport report,
    BattleArt art,
  ) => BattleGame(
    report: report,
    art: art,
    audio: ref.read(gameAudioProvider),
    onFinished: () {
      if (!mounted || _outcome != null) return;
      final outcome = mission.settle(report);
      if (outcome.reportRoute case final route?) {
        unawaited(
          Navigator.pushReplacementNamed(
            context,
            route,
            arguments: outcome.reportArgument,
          ),
        );
        return;
      }
      setState(() => _outcome = outcome);
    },
    playsFilm: ref.read(settingsProvider).contains(GameSetting.film),
    onHeavyHit: ref.read(hapticsProvider),
  )..speed = _speed.toDouble();

  void _toggleSpeed() {
    setState(() => _speed = _speed == 1 ? 2 : 1);
    _game?.speed = _speed.toDouble();
  }

  /// Trận kế có hội thoại thì sang màn đó trước, rồi nó mở lại màn trận.
  void _next(BattleMission mission) {
    if (mission.storyChapter == null) return _start(mission);
    unawaited(
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.bossTalk,
        arguments: mission,
      ),
    );
  }

  void _start(BattleMission mission) {
    setState(() {
      _mission = mission;
      _game = null;
      _outcome = null;
      _hasFailed = false;
    });
    unawaited(_prepare());
  }

  void _leave() {
    final route = _outcome?.leaveRoute;
    final navigator = Navigator.of(context);
    if (route == null) return navigator.pop();
    unawaited(
      navigator.pushReplacementNamed(route, arguments: _outcome?.leaveArgument),
    );
  }

  /// Game còn vẽ khung cuối trong lúc bị thay; bỏ hình sau khung đó.
  void _releaseArt() {
    final art = _art;
    _art = null;
    if (art != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => art.dispose());
    }
  }

  @override
  void dispose() {
    _meter.stop();
    _releaseArt();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(coachHoldProvider, (_, isHeld) {
      isHeld ? _game?.pauseEngine() : _game?.resumeEngine();
    });
    final game = _game;
    final outcome = _outcome;
    return PopScope(
      // Đang đánh thì vuốt về không thoát trận.
      canPop: game == null || outcome != null,
      child: Scaffold(
        backgroundColor: AppColors.deepTeal,
        body: game == null
            ? Center(
                child: _hasFailed
                    ? GameButton(
                        AppStrings.battleLoadError,
                        onPressed: () => _start(_mission),
                      )
                    : const CircularProgressIndicator(color: AppColors.gold),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  GameWidget(key: ObjectKey(game), game: game),
                  ValueListenableBuilder(
                    valueListenable: game.isFilmPlaying,
                    builder: (_, isFilmPlaying, child) => isFilmPlaying
                        ? const BattleFilmHint()
                        : outcome != null
                        ? const SizedBox.shrink()
                        : child!,
                    child: BattleHudBars(
                      game: game,
                      mission: _mission,
                      speed: _speed,
                      onSpeed: _toggleSpeed,
                      onSkip: game.skipToEnd,
                    ),
                  ),
                  if (outcome != null)
                    BattleResult(
                      title: _mission.title,
                      report: game.report,
                      art: game.art,
                      outcome: outcome,
                      onNext: _next,
                      onRetry: _start,
                      onLeave: _leave,
                    ),
                ],
              ),
      ),
    );
  }
}
