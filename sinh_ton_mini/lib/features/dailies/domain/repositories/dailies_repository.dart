import '../entities/dailies_state.dart';
import '../run_report.dart';

/// Lưu và cập nhật trạng thái nhiệm vụ hằng ngày. Mọi thao tác tự sang ngày
/// trước khi làm, và tự cộng thưởng chưa nhận của ngày cũ qua `onGrantCoins`.
abstract interface class DailiesRepository {
  /// Trạng thái của hôm nay (đã sang ngày khi mở repo).
  DailiesState get current;

  /// Phát giá trị mới sau mỗi thay đổi.
  Stream<DailiesState> get changes;

  /// Cộng kết quả một ván vào các việc.
  void recordRun(RunReport report);

  /// Nhận thưởng việc ở [index]. Trả về số xu đã cộng (0 nếu không nhận được).
  int claimQuest(int index);

  /// Mở rương ngày. Trả về số xu đã cộng (0 nếu không mở được).
  int claimChest({required bool withVideo});
}
