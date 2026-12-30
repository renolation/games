/// [off] là game chơi trên máy như cũ, không có tài khoản. Chưa có chế độ nối
/// server thật.
enum AccountMode { off, test }

/// Server giả giữ mọi thứ ngay trong máy, nên bản phát hành không bao giờ được
/// dùng, kể cả khi lỡ bật cờ lúc dựng.
AccountMode accountModeFor({required bool testFlag, required bool isRelease}) =>
    testFlag && !isRelease ? AccountMode.test : AccountMode.off;
