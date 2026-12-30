/// Một giao dịch đi qua các bước này theo thứ tự. Tên được ghi vào file lưu và
/// sau này gửi cho máy chủ nên không đổi.
enum PurchaseState {
  /// Đã bấm mua, chưa biết cửa hàng có thu tiền không.
  pending,

  /// Biên nhận hợp lệ, quà chưa vào túi.
  verified,

  /// Quà đã vào túi.
  granted,

  /// Cửa hàng đã hoàn tiền: mọi quyền từ giao dịch này không còn.
  refunded,
}

/// Một lần mua. Quyền VIP, thẻ, quỹ đều tính lại được từ danh sách này.
class Purchase {
  const Purchase({
    required this.id,
    required this.productId,
    required this.price,
    required this.time,
    this.state = PurchaseState.pending,
    this.period = 0,
    this.isTest = false,
  });

  /// UUID riêng của giao dịch. Cùng một mã thì quà chỉ được trao một lần.
  final String id;
  final String productId;

  /// Giá lúc mua, tính bằng đồng.
  final int price;
  final DateTime time;
  final PurchaseState state;

  /// Ngày, tuần hoặc mùa mà gói thuộc về, chốt lúc bấm mua để chỉnh giờ máy
  /// không làm mất gói đã trả tiền.
  final int period;

  /// Mua bằng cửa hàng giả, không trừ tiền.
  final bool isTest;

  Purchase withState(PurchaseState state) => Purchase(
    id: id,
    productId: productId,
    price: price,
    time: time,
    state: state,
    period: period,
    isTest: isTest,
  );
}
