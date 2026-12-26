import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_di.dart';
import '../../../progression/presentation/providers/progress_notifier.dart';
import '../../dailies_di.dart';
import '../../domain/ad_chest.dart';
import '../../domain/daily_config.dart';
import '../../domain/day_stamp.dart';
import '../../domain/entities/dailies_state.dart';

final dailiesProvider = NotifierProvider<DailiesNotifier, DailiesState>(
  DailiesNotifier.new,
);

class DailiesNotifier extends Notifier<DailiesState> {
  @override
  DailiesState build() {
    final repository = ref.watch(dailiesRepositoryProvider);
    // Ván chơi cũng ghi nhiệm vụ vào repository, nên phải nghe thay đổi từ đó.
    final subscription = repository.changes.listen((next) => state = next);
    ref.onDispose(subscription.cancel);
    return repository.current;
  }

  int get _today => epochDay(ref.read(clockProvider)());

  /// Hôm nay đã điểm danh chưa.
  bool get canCheckIn => state.streak.canClaim(_today);

  /// Chuỗi ngày sẽ đạt nếu điểm danh bây giờ.
  int get pendingStreak => state.streak.pendingStreak(_today);

  /// Rương quảng cáo đã sẵn sàng chưa.
  bool get isChestReady => state.chest.isReady(
    ref.read(clockProvider)(),
    DailyConfig.adChestCooldown,
  );

  /// Thời gian còn lại tới khi rương sẵn sàng.
  Duration get chestRemaining => state.chest.remaining(
    ref.read(clockProvider)(),
    DailyConfig.adChestCooldown,
  );

  /// Điểm danh hôm nay. Trả về số xu nhận được (0 nếu đã điểm danh).
  int checkIn() {
    final (streak, reward) = state.streak.claim(
      _today,
      rewards: DailyConfig.loginStreakRewards,
    );
    if (reward == 0) return 0;
    _save(state.copyWith(streak: streak));
    _grant(reward);
    return reward;
  }

  /// Nhận thưởng nhiệm vụ ở [index]. Trả về số xu (0 nếu chưa xong/đã nhận).
  int claimQuest(int index) {
    final (quests, reward) = state.quests.claim(index);
    if (reward == 0) return 0;
    _save(state.copyWith(quests: quests));
    _grant(reward);
    return reward;
  }

  /// Mở rương sau khi người chơi xem xong video có thưởng. Trả về số xu (0 nếu
  /// rương chưa hồi).
  int openChest() {
    final now = ref.read(clockProvider)();
    if (!state.chest.isReady(now, DailyConfig.adChestCooldown)) return 0;
    _save(state.copyWith(chest: AdChest(lastOpened: now)));
    _grant(DailyConfig.adChestReward);
    return DailyConfig.adChestReward;
  }

  void _save(DailiesState next) =>
      ref.read(dailiesRepositoryProvider).save(next);

  void _grant(int coins) => ref.read(progressProvider.notifier).addCoins(coins);
}
