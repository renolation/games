import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Người chơi vừa bấm "Tiếp tục màn N" ở màn Chọn bản đồ. Ván kế tiếp sẽ dựng
/// lại từ checkpoint thay vì bắt đầu mới. Mọi luồng bắt đầu ván mới (chọn nhân
/// vật, chơi lại) phải gọi [clear] để không vô tình chơi tiếp ván cũ.
final resumeRequestProvider = NotifierProvider<ResumeRequestNotifier, bool>(
  ResumeRequestNotifier.new,
);

class ResumeRequestNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void request() => state = true;

  void clear() => state = false;
}
