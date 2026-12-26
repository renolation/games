import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/permanent_upgrade.dart';
import '../../domain/entities/player_progress.dart';
import '../../domain/entities/skin.dart';
import '../../progression_di.dart';

final progressProvider = NotifierProvider<ProgressNotifier, PlayerProgress>(
  ProgressNotifier.new,
);

class ProgressNotifier extends Notifier<PlayerProgress> {
  @override
  PlayerProgress build() {
    final repository = ref.watch(progressRepositoryProvider);
    // Ván chơi cũng ghi vào repository, nên phải nghe thay đổi từ đó.
    final subscription = repository.changes.listen((next) => state = next);
    ref.onDispose(subscription.cancel);
    return repository.current;
  }

  void buy(PermanentUpgradeType type) =>
      ref.read(progressRepositoryProvider).save(state.buy(type));

  void useSkin(Skin skin) =>
      ref.read(progressRepositoryProvider).save(state.useSkin(skin));

  /// Cộng xu (thưởng hằng ngày, rương quảng cáo, điểm danh).
  void addCoins(int amount) {
    if (amount <= 0) return;
    ref.read(progressRepositoryProvider).save(state.addCoins(amount));
  }
}
