import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../ads_di.dart';

/// Chỗ đặt banner ở đáy màn hình. Luôn giữ nguyên chiều cao, để banner tải xong
/// không đẩy các nút khiến người chơi bấm nhầm vào quảng cáo.
class BannerAdSlot extends ConsumerWidget {
  const BannerAdSlot({super.key});

  static const _width = 320.0;
  static const _height = 50.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canRequestAds = ref.watch(
      adStatusProvider.select((status) => status.canRequestAds),
    );
    return SafeArea(
      top: false,
      child: SizedBox(
        width: _width,
        height: _height,
        child: canRequestAds ? ref.watch(bannerAdProvider) : null,
      ),
    );
  }
}
