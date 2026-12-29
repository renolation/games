import '../../../../core/entities/bounty.dart';

/// Quà đổi bằng video. Tên enum là khóa trong dữ liệu và file lưu.
enum VideoGift { gold, order, idle, jade }

/// Mỗi ngày được xem [limit] lần cho một loại quà.
typedef VideoOffer = ({Bounty bounty, int limit});
