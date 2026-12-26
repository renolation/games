import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Cờ cho biết màn chơi đang mở. Quảng cáo mở app đọc cờ này để không hiện
/// trong trận (chỉ hiện ở Trang chủ và các menu).
///
/// Là một vật thể thay đổi được, không phải state của provider, để màn chơi đặt
/// được cờ ngay trong `dispose` — nơi Riverpod không cho sửa state provider.
class MatchPresence {
  bool inMatch = false;
}

final matchPresenceProvider = Provider<MatchPresence>((ref) => MatchPresence());
