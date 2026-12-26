import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_di.dart';
import '../../dailies_di.dart';
import '../../domain/entities/dailies_state.dart';

final dailiesProvider = NotifierProvider<DailiesNotifier, DailiesState>(
  DailiesNotifier.new,
);

/// Giữ sống suốt phiên: ván chơi ghi tiến độ qua repository, màn Nhiệm vụ đọc
/// từ đây. Repository tự sang ngày và cộng thưởng chưa nhận.
class DailiesNotifier extends Notifier<DailiesState> {
  @override
  DailiesState build() {
    final repository = ref.watch(dailiesRepositoryProvider);
    final subscription = repository.changes.listen((next) => state = next);
    ref.onDispose(subscription.cancel);
    return repository.current;
  }

  /// Thời gian còn lại tới 0 giờ hôm sau (giờ máy), để hiện "việc mới sau …".
  Duration get timeUntilRollover {
    final now = ref.read(clockProvider)();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    return tomorrow.difference(now);
  }

  /// Nhận thưởng việc ở [index]. Trả về số xu (0 nếu chưa xong/đã nhận).
  int claimQuest(int index) =>
      ref.read(dailiesRepositoryProvider).claimQuest(index);

  /// Mở rương ngày. [withVideo] true thì gấp đôi thưởng. Trả về số xu.
  int claimChest({required bool withVideo}) =>
      ref.read(dailiesRepositoryProvider).claimChest(withVideo: withVideo);
}
