import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_di.dart';
import '../../../progression/domain/repositories/progress_repository.dart';
import '../../../progression/progression_di.dart';
import '../../domain/balance.dart';
import '../../domain/entities/run_state.dart';
import '../../domain/entities/upgrade_type.dart';
import '../../domain/upgrade_roller.dart';

final runProvider = NotifierProvider.autoDispose<RunNotifier, RunState>(
  RunNotifier.new,
);

/// Điều khiển các bước chuyển của một ván. Lời gọi không hợp với [RunPhase]
/// hiện tại bị bỏ qua, nên bấm đúp nút không nhận thưởng hay chuyển màn hai lần.
class RunNotifier extends Notifier<RunState> {
  late Random _random;
  late ProgressRepository _progress;

  @override
  RunState build() {
    _random = ref.watch(randomProvider);
    _progress = ref.watch(progressRepositoryProvider);
    return _newRun();
  }

  RunState _newRun() => RunState.start(
    permanentHpLevel: _progress.current.hpLevel,
    permanentDamageLevel: _progress.current.damageLevel,
  );

  void restart() => state = _newRun();

  void pause() => _move(from: RunPhase.playing, to: RunPhase.paused);

  void resume() => _move(from: RunPhase.paused, to: RunPhase.playing);

  void abandon() {
    if (state.phase == RunPhase.paused) _finish(completed: false);
  }

  void win() {
    if (state.phase == RunPhase.playing) _finish(completed: true);
  }

  /// Hết giờ mà còn sống là thắng.
  void updateClock(int secondsLeft) {
    if (state.phase != RunPhase.playing) return;
    state = state.copyWith(secondsLeft: max(0, secondsLeft));
    if (secondsLeft <= 0) win();
  }

  void addKill() {
    if (!_isInAction) return;
    state = state.copyWith(kills: state.kills + 1);
  }

  void takeDamage(int amount) {
    if (state.phase != RunPhase.playing) return;
    if (amount >= state.hp) return die();
    state = state.copyWith(hp: state.hp - amount);
  }

  /// Hạ địch và nhặt XP được tính cả khi vừa chuyển sang chọn nâng cấp, vì
  /// chúng có thể xảy ra trong cùng frame với viên XP làm lên cấp.
  bool get _isInAction =>
      state.phase == RunPhase.playing ||
      state.phase == RunPhase.choosingUpgrade;

  void gainXp(int amount) {
    if (!_isInAction) return;
    state = state.copyWith(xp: state.xp + amount);
    _levelUpIfReady();
  }

  void chooseUpgrade(UpgradeType type) {
    if (state.phase != RunPhase.choosingUpgrade ||
        !state.options.contains(type)) {
      return;
    }
    final upgrades = {...state.upgrades, type: (state.upgrades[type] ?? 0) + 1};
    state = state.copyWith(
      phase: RunPhase.playing,
      upgrades: upgrades,
      options: const [],
      hp: type == UpgradeType.maxHp ? state.hp + Balance.hpPerUpgrade : null,
    );
    // XP dư có thể đủ cho thêm một cấp nữa.
    _levelUpIfReady();
  }

  void rerollUpgrades() {
    if (state.phase != RunPhase.choosingUpgrade || state.rerollUsed) return;
    state = state.copyWith(
      rerollUsed: true,
      options: rollUpgrades(_random, state.upgrades, avoid: state.options),
    );
  }

  /// Mỗi ván chỉ hồi sinh một lần, nên lần gục thứ hai vào thẳng kết quả.
  void die() {
    if (state.phase != RunPhase.playing) return;
    state = state.copyWith(hp: 0);
    if (state.reviveUsed) {
      _finish(completed: true);
    } else {
      state = state.copyWith(phase: RunPhase.reviving);
    }
  }

  void revive() {
    if (state.phase != RunPhase.reviving) return;
    state = state.copyWith(
      hp: (state.maxHp * Balance.reviveHpRatio).round(),
      phase: RunPhase.playing,
      reviveUsed: true,
    );
  }

  void declineRevive() {
    if (state.phase == RunPhase.reviving) _finish(completed: true);
  }

  void doubleCoins() {
    if (state.phase != RunPhase.finished || state.coinsDoubled) return;
    _progress.save(_progress.current.addCoins(state.coins));
    state = state.copyWith(coinsDoubled: true);
  }

  void _levelUpIfReady() {
    while (state.phase == RunPhase.playing && state.xp >= state.xpNeeded) {
      final options = rollUpgrades(_random, state.upgrades);
      state = state.copyWith(
        level: state.level + 1,
        xp: state.xp - state.xpNeeded,
        options: options,
        phase: options.isEmpty ? null : RunPhase.choosingUpgrade,
      );
    }
  }

  /// Ghi thưởng ngay khi ván kết thúc, để tắt app ở màn kết quả không mất xu.
  void _finish({required bool completed}) {
    state = state.copyWith(phase: RunPhase.finished);
    _progress.save(
      _progress.current.withFinishedRun(
        score: state.score,
        coins: state.coins,
        completed: completed,
      ),
    );
  }

  void _move({required RunPhase from, required RunPhase to}) {
    if (state.phase == from) state = state.copyWith(phase: to);
  }
}
