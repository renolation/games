import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_strings.dart';
import '../../../core/core_di.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_tab_bar.dart';
import '../../../core/widgets/home_tab_bar.dart';
import '../../../core/widgets/reward_popup.dart';
import '../../../core/widgets/route_watcher.dart';
import '../../campaign/campaign_di.dart';
import '../../inventory/inventory_di.dart';
import '../domain/entities/tutorial_script.dart';
import '../tutorial_di.dart';
import 'widgets/coach_overlay.dart';
import 'widgets/feature_intro.dart';

/// Lớp phủ hướng dẫn nằm trên mọi màn và cửa sổ. Người chơi bấm vào nút thật;
/// lớp này chỉ chừa sáng đúng một chỗ và chặn phần còn lại.
class TutorialLayer extends ConsumerStatefulWidget {
  const TutorialLayer({required this.child, this.onQuietHome, super.key});

  final Widget child;

  /// Gọi đều khi người chơi đứng ở màn chính và không có mục nào để chỉ.
  final VoidCallback? onQuietHome;

  @override
  ConsumerState<TutorialLayer> createState() => _TutorialLayerState();
}

class _TutorialLayerState extends ConsumerState<TutorialLayer>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// Nút không hiện quá lâu thì tự mở lại màn có nút đó.
  static const _patience = Duration(milliseconds: 1500);
  static const _pause = Duration(milliseconds: 1200);
  static const _glimpse = Duration(milliseconds: 1400);
  static const _idleHint = Duration(seconds: 8);
  static const _idleHintUntilStage = 20;
  static const _drum = 'map.drum';

  late final Ticker _ticker = createTicker(_tick);
  late final Timer _watch;
  final _layerKey = GlobalKey();

  Duration _now = Duration.zero;
  Duration _missingSince = Duration.zero;
  Rect? _hole;

  /// Lúc nút của bước [TutorialStep.waitsALittle] vừa hiện.
  Duration? _seenSince;
  bool _isTapInHole = false;
  bool _isBusy = false;
  DateTime _lastTouch = DateTime(2000);
  Rect? _hint;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lastTouch = ref.read(clockProvider)();
    // Ngoài lúc đang chỉ thì chỉ cần nhìn thưa, không vẽ lại từng khung.
    _watch = Timer.periodic(
      const Duration(milliseconds: 300),
      (_) => _lookAround(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _watch.cancel();
    _ticker.dispose();
    super.dispose();
  }

  /// Nút quay lại của máy không được phá bước đang chỉ.
  @override
  Future<bool> didPopRoute() async => _isBlocking;

  TutorialRun? get _run => ref.read(tutorialProvider);

  bool _isReady(TutorialRun run) =>
      run.step.when.isMet(ref.read(tutorialFactsProvider));

  bool get _isBlocking {
    final run = _run;
    if (run == null) return false;
    return _hole != null ||
        _seenSince != null ||
        !(run.step.isPatient || !_isReady(run));
  }

  void _lookAround() {
    if (!mounted || _isBusy) return;
    final watcher = ref.read(routeWatcherProvider);
    if (_run case final run?) {
      // Thua trận rồi về nhà: bước đang chờ không tới nữa, chỉ lại từ đầu mục.
      if (watcher.isAtHome && run.step.isPatient) {
        final gift = ref.read(tutorialProvider.notifier).start(run.section);
        _run == null ? _handle(gift) : _enterStep();
      }
      return;
    }
    if (!watcher.isAtHome) return _setHint(null);
    final section = ref.read(tutorialProvider.notifier).nextSection();
    if (section != null) {
      _setHint(null);
      unawaited(_begin(section));
      return;
    }
    widget.onQuietHome?.call();
    final isStill =
        ref.read(clockProvider)().difference(_lastTouch) >= _idleHint;
    final isEarly =
        ref.read(campaignProvider).normalCleared < _idleHintUntilStage;
    _setHint(isStill && isEarly ? _rectOf(_drum) : null);
  }

  void _setHint(Rect? hint) {
    if (hint != _hint) setState(() => _hint = hint);
  }

  Rect? _rectOf(String spot) {
    final layer = _layerKey.currentContext?.findRenderObject();
    return layer == null
        ? null
        : ref.read(coachTargetsProvider).rectOf(spot, layer);
  }

  Future<void> _begin(TutorialSection section) async {
    final done = ref.read(tutorialProvider.notifier).finishIfDone(section);
    if (done != null) return _handle(done);
    _isBusy = true;
    final navigator = ref.read(navigatorKeyProvider).currentState!;
    if (section.feature case final feature?) {
      await showFeatureIntro(navigator.context, feature);
    }
    if (!mounted) return;
    final gift = ref.read(tutorialProvider.notifier).start(section);
    _isBusy = false;
    _run == null ? _handle(gift) : _startPointing();
  }

  void _startPointing() {
    _missingSince = _now = Duration.zero;
    if (!_ticker.isActive) unawaited(_ticker.start());
    _enterStep();
  }

  void _enterStep() {
    _hole = null;
    _seenSince = null;
    _missingSince = _now;
    if (_run?.step.opensRoute ?? false) _openPlace(_run!.step);
    setState(() {});
  }

  void _openPlace(TutorialStep step) {
    final navigator = ref.read(navigatorKeyProvider).currentState!;
    if (step.tab == null && step.route == null) return;
    navigator.popUntil((route) => route.isFirst);
    if (step.tab case final tab?) {
      ref.read(homeTabProvider.notifier).open(GameTab.values.byName(tab));
    }
    if (step.route case final route?) {
      unawaited(navigator.pushNamed(route, arguments: step.argument));
    }
  }

  void _tick(Duration elapsed) {
    _now = elapsed;
    final run = _run;
    if (run == null) return;
    final step = run.step;
    var hole = _isReady(run) ? _rectOf(step.spot) : null;
    if (hole != null) {
      _missingSince = _now;
    } else if (!step.isPatient &&
        _isReady(run) &&
        _now - _missingSince > _patience) {
      _missingSince = _now;
      _recover();
      return;
    }
    if (step.waitsALittle && hole != null && _hole == null) {
      if (_seenSince == null) setState(() => _seenSince = _now);
      if (_now - _seenSince! < _glimpse) hole = null;
    }
    if (hole != _hole) {
      setState(() => _hole = hole);
      ref
          .read(coachHoldProvider.notifier)
          .set(isHeld: step.isInfo && hole != null);
    }
  }

  /// Nút không có trên màn: mở chỗ của bước này, bước không có chỗ riêng thì
  /// làm lại từ đầu mục.
  void _recover() {
    final run = _run!;
    if (run.step.isOptional) return _advance(run);
    if (run.step.tab == null && run.step.route == null) {
      final controller = ref.read(tutorialProvider.notifier);
      var gift = controller.start(run.section);
      // Thoát app ở màn không mở lại được, như vừa rút tướng xong: bước đó
      // không bao giờ hiện nữa, phải đi tiếp tới bước có chỗ để mở.
      while (_run != null &&
          _run!.step.tab == null &&
          _run!.step.route == null) {
        gift = controller.advance();
      }
      if (_run == null) return _handle(gift);
    }
    _openPlace(_run!.step);
  }

  void _onDown(PointerDownEvent event) {
    _lastTouch = ref.read(clockProvider)();
    _setHint(null);
    final isInfo = _run?.step.isInfo ?? false;
    _isTapInHole =
        _hole != null && (isInfo || _hole!.contains(event.localPosition));
  }

  void _onUp(PointerUpEvent event) {
    final hole = _hole;
    if (!_isTapInHole || hole == null) return;
    _isTapInHole = false;
    if (!(_run!.step.isInfo || hole.contains(event.localPosition))) return;
    // Đợi nút thật xử lý cú chạm này xong đã.
    Timer.run(_afterTap);
  }

  void _afterTap() {
    final run = _run;
    if (!mounted || run == null) return;
    _advance(run);
  }

  void _advance(TutorialRun run) {
    final controller = ref.read(tutorialProvider.notifier);
    ref.read(coachHoldProvider.notifier).set(isHeld: false);
    final repeats = run.step.untilDone || run.step.trainTo != null;
    _handle(repeats ? controller.refresh() : controller.advance());
    final next = _run;
    if (next == null) {
      if (run.section.leadsOn) unawaited(_leadOn());
      return;
    }
    // Nâng tiếp cùng một tướng thì ở yên màn cũ.
    final isSamePlace =
        repeats &&
        next.index == run.index &&
        next.step.argument == run.step.argument;
    isSamePlace ? setState(() {}) : _enterStep();
  }

  /// Đợi một nhịp cho người chơi thấy kết quả rồi mới sang mục kế.
  Future<void> _leadOn() async {
    if (_isBusy) return;
    _isBusy = true;
    await Future<void>.delayed(_pause);
    _isBusy = false;
    if (!mounted || _run != null) return;
    final section = ref.read(tutorialProvider.notifier).nextSection();
    if (section != null) await _begin(section);
  }

  void _skip() => _handle(ref.read(tutorialProvider.notifier).skip());

  /// Dọn lớp phủ khi hết mục và báo quà nếu có.
  void _handle(TutorialGift? gift) {
    if (_run != null) return;
    _ticker.stop();
    _seenSince = null;
    ref.read(coachHoldProvider.notifier).set(isHeld: false);
    setState(() => _hole = null);
    if (gift == null || gift.reward.isEmpty) return;
    unawaited(_showGift(gift));
  }

  Future<void> _showGift(TutorialGift gift) async {
    _isBusy = true;
    final navigator = ref.read(navigatorKeyProvider).currentState!
      ..popUntil((route) => route.isFirst);
    await showRewards(
      navigator.context,
      title: gift.section.giftTitle ?? AppStrings.rewards,
      message: gift.section.giftText,
      tiles: ref.read(rewardTilesProvider)(gift.reward),
      button: AppStrings.claim,
    );
    _isBusy = false;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(tutorialProvider, (before, now) {
      if (before == null && (now?.section.isReplay ?? false)) _startPointing();
    });
    final run = ref.watch(tutorialProvider);
    final hole = _hole;
    final hint = _hint;
    return Listener(
      key: _layerKey,
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onDown,
      onPointerUp: _onUp,
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (run != null && hole != null)
            CoachOverlay(
              hole: hole,
              step: run.step,
              time: _now.inMilliseconds / 1000,
              onSkip: _skip,
            )
          else if (_isBlocking)
            const ModalBarrier(dismissible: false, color: Color(0x00000000))
          else if (hint != null)
            IgnorePointer(child: CoachFinger(hint, bob: 0)),
        ],
      ),
    );
  }
}
