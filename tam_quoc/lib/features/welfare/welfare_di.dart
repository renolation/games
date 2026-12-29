import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_strings.dart';
import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/reward.dart';
import '../../core/time/elapsed.dart';
import '../inventory/inventory_di.dart';
import '../mail/mail_di.dart';
import 'data/welfare_codecs.dart' as codecs;
import 'domain/entities/welfare.dart';

const welfareSlice = codecs.welfareSlice;

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final welfareRulesProvider = Provider<WelfareRules>(
  (ref) => throw StateError('welfareRulesProvider must be overridden'),
);

final welfareProvider = Provider<Welfare>(
  (ref) =>
      ref.watch(gameSaveProvider.select((save) => save.read(welfareSlice))),
);

final canSignProvider = Provider<bool>(
  (ref) => ref.watch(welfareProvider).canSign(ref.watch(todayProvider)),
);

final hasLoginGiftProvider = Provider<bool>(
  (ref) => ref.watch(welfareProvider).canClaimLogin,
);

/// Có rương online mở được. Tự xem lại khi tới giờ của rương kế.
final hasOnlineChestProvider = Provider<bool>((ref) {
  final welfare = ref.watch(welfareProvider);
  final start = ref.watch(onlineSessionProvider);
  final played = ref.read(onlineSessionProvider.notifier).played;
  final waiting = <Duration>[];
  for (final (index, chest)
      in ref.watch(welfareRulesProvider).onlineChests.indexed) {
    if (welfare.onlineClaims.contains(index)) continue;
    if (played >= chest.after) return true;
    waiting.add(chest.after - played);
  }
  if (start != null && waiting.isNotEmpty) {
    final timer = Timer(waiting.first, ref.invalidateSelf);
    ref.onDispose(timer.cancel);
  }
  return false;
});

/// Màn Phúc Lợi có việc mới, không tính quà đăng nhập có biểu tượng riêng.
final hasWelfareNewsProvider = Provider<bool>(
  (ref) => ref.watch(canSignProvider) || ref.watch(hasOnlineChestProvider),
);

/// Lúc bắt đầu lượt chơi đang tính giờ; null khi game đang ẩn.
final onlineSessionProvider = NotifierProvider<OnlineSession, DateTime?>(
  OnlineSession.new,
);

class OnlineSession extends Notifier<DateTime?> {
  @override
  DateTime? build() => null;

  DateTime get _now => ref.read(clockProvider)();

  /// Hôm nay đã chơi bao lâu, tính cả lượt đang chạy.
  Duration get played => ref.read(welfareProvider).online + _running;

  Duration get _running => state == null
      ? Duration.zero
      : elapsedSince(state!, now: _now, cap: const Duration(days: 1));

  void start() => state ??= _now;

  /// Cất giờ đã chơi vào file lưu.
  void stop() {
    final time = _running;
    state = null;
    if (time < const Duration(seconds: 1)) return;
    ref
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) =>
              draft.update(welfareSlice, (welfare) => welfare.play(time)),
        );
  }
}

final welfareControllerProvider = Provider<WelfareController>(
  WelfareController.new,
);

class WelfareController {
  WelfareController(this._ref);

  final Ref _ref;

  WelfareRules get _rules => _ref.read(welfareRulesProvider);
  Welfare get _welfare => _ref.read(welfareProvider);

  /// Sang ngày mới: gửi thư các rương online quên mở, rồi đếm lại từ đầu.
  void startDay() {
    final today = _ref.read(todayProvider);
    if (!today.startsAfter(_welfare.onlineDay)) return;
    final session = _ref.read(onlineSessionProvider.notifier);
    final isPlaying = _ref.read(onlineSessionProvider) != null;
    session.stop();
    final old = _welfare;
    var missed = Reward.none;
    for (final (index, chest) in _rules.onlineChests.indexed) {
      if (old.online < chest.after || old.onlineClaims.contains(index)) {
        continue;
      }
      missed += chest.reward;
    }
    _ref.read(gameSaveProvider.notifier).commit((draft) {
      if (!missed.isEmpty) {
        _ref
            .read(mailControllerProvider)
            .send(
              draft,
              title: AppStrings.onlineMailTitle,
              text: AppStrings.onlineMailText,
              reward: missed,
            );
      }
      draft.write(welfareSlice, old.startDay(today));
    });
    if (isPlaying) session.start();
  }

  /// Điểm danh hôm nay; null khi đã điểm danh.
  ({Reward reward, bool isBonus})? sign() {
    final today = _ref.read(todayProvider);
    if (!_welfare.canSign(today)) return null;
    final next = _welfare.sign(today);
    final reward = _rules.signRewardFor(next.signs);
    _give(next, reward);
    return (reward: reward, isBonus: _rules.isBonusSign(next.signs));
  }

  /// Nhận quà đăng nhập kế tiếp; null khi chưa tới ngày.
  Reward? claimLogin() {
    if (!_welfare.canClaimLogin) return null;
    final reward = _rules.loginRewards[_welfare.loginClaims];
    _give(_welfare.claimLogin(), reward, activity: Activity.login);
    return reward;
  }

  /// Mở một rương online; null khi chưa đủ giờ hoặc đã mở.
  Reward? openChest(int index) {
    final chest = _rules.onlineChests[index];
    final played = _ref.read(onlineSessionProvider.notifier).played;
    if (played < chest.after || _welfare.onlineClaims.contains(index)) {
      return null;
    }
    _give(_welfare.claimOnline(index), chest.reward);
    return chest.reward;
  }

  void _give(Welfare next, Reward reward, {Activity? activity}) =>
      _ref.read(gameSaveProvider.notifier).commit((draft) {
        draft.write(welfareSlice, next);
        if (activity != null) {
          _ref.read(activityTrackerProvider)(draft, activity);
        }
        _ref.read(rewardGranterProvider).grant(draft, reward);
      });
}
