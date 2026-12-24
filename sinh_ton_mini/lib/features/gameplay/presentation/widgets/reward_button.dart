import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../ads/ads_di.dart';

/// Nút xem video có thưởng. Đang tải video kế tiếp thì khóa nút; tải lỗi thì ẩn
/// hẳn cho tới khi có video, để không mời xem thứ không mở được.
class RewardButton extends ConsumerWidget {
  const RewardButton({
    required this.label,
    required this.onEarned,
    this.subtitle,
    this.note,
    this.height = 60,
    super.key,
  });

  final String label;
  final String? subtitle;

  /// Dòng chữ nhỏ dưới nút, ẩn hiện cùng với nút.
  final String? note;
  final double height;
  final VoidCallback onEarned;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (isReady, isLoading) = ref.watch(
      adStatusProvider.select(
        (status) => (status.rewardedReady, status.rewardedLoading),
      ),
    );
    if (!isReady && !isLoading) return const SizedBox.shrink();
    final note = this.note;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MenuButton(
          label: isReady ? label : AppStrings.videoLoading,
          subtitle: isReady ? subtitle : null,
          isVideo: true,
          height: height,
          onPressed: isReady
              ? () => ref
                    .read(adCoordinatorProvider)
                    .showRewarded(onEarned: onEarned)
              : null,
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            child: Text(
              note,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ),
      ],
    );
  }
}
