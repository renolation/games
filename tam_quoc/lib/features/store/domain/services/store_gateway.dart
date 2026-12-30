/// Biên nhận của cửa hàng cho một lần mua. [purchaseId] là UUID game gửi kèm
/// lúc mua, để nối biên nhận với giao dịch đã lưu.
typedef StoreReceipt = ({String purchaseId, String productId, String token});

enum StoreAnswer {
  /// Đã trả tiền, có biên nhận.
  paid,

  /// Người chơi tự hủy.
  cancelled,

  /// Mất mạng hoặc cửa hàng chưa trả lời: có thể đã trừ tiền, phải kiểm lại.
  unknown,
}

/// Cổng duy nhất tới nơi thu tiền. Bản thử là cửa hàng giả trong máy; cửa hàng
/// thật sau này chỉ cần thêm một bản cài đặt.
abstract interface class StoreGateway {
  Future<({StoreAnswer answer, StoreReceipt? receipt})> buy({
    required String purchaseId,
    required String productId,
    required int price,
  });

  /// Các lần đã trả tiền mà game chưa báo là trao xong.
  Future<List<StoreReceipt>> unfinished();

  /// Các gói dùng mãi mà tài khoản cửa hàng này đã mua.
  Future<List<StoreReceipt>> owned();

  /// Báo đã trao quà, cửa hàng không nhắc lại nữa.
  Future<void> finish(StoreReceipt receipt);
}

/// Kiểm biên nhận trước khi trao quà. Sau này hỏi máy chủ của game.
abstract interface class PurchaseVerifier {
  Future<bool> isValid(StoreReceipt receipt);
}
