import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/balance.dart';

/// Chỉ số bản đồ Phiêu lưu mang vào ván kế tiếp, đếm từ 0. Giữ lựa chọn lần
/// trước cho tới khi tắt app.
final selectedMapProvider = NotifierProvider<SelectedMapNotifier, int>(
  SelectedMapNotifier.new,
);

class SelectedMapNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void pick(int index) {
    if (index < 0 || index >= Balance.mapCount) return;
    state = index;
  }
}
