/// [off] ẩn mọi lối vào và không tính giao dịch thử. Chưa có chế độ bán thật.
enum StoreMode { off, test }

/// Cờ mua thử không có tác dụng ở bản phát hành, kể cả khi lỡ bật lúc dựng:
/// nếu không thì ai cũng lấy được ngọc miễn phí.
StoreMode storeModeFor({required bool testFlag, required bool isRelease}) =>
    testFlag && !isRelease ? StoreMode.test : StoreMode.off;
