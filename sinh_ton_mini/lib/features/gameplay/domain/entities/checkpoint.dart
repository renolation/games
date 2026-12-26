import 'loadout.dart';
import 'run_wallet.dart';

/// Ván Phiêu lưu đang dở, lưu lại ở đầu mỗi màn. Vào lại thì chơi tiếp từ đầu
/// màn này, giữ nguyên vũ khí, đồ, ngọc và cấp.
///
/// Chỉ giữ đúng những gì cần dựng lại ván: vị trí, đạn, địch theo frame không
/// lưu vì mỗi lần vào lại màn bắt đầu lại từ đầu.
class Checkpoint {
  const Checkpoint({
    required this.mapIndex,
    required this.wave,
    required this.skinNumber,
    required this.loadout,
    required this.wallet,
    this.usedRevive = false,
  });

  /// Bản đồ của ván, đếm từ 0.
  final int mapIndex;

  /// Màn sẽ chơi lại khi vào lại, đếm từ 1.
  final int wave;

  /// Số của nhân vật đang dùng, để dựng lại điểm mạnh/yếu.
  final int skinNumber;

  final Loadout loadout;
  final RunWallet wallet;

  /// Ván đã hồi sinh ít nhất một lần, để sao 2 (không hồi sinh) tính đúng khi
  /// chơi tiếp một ván dở.
  final bool usedRevive;
}
