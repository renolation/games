import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';

/// Hàng sao của một bản đồ. [mask] là bitmask 3 bit (bit 0..2); bit bật thì sao
/// sáng. [newMask] (nếu có) tô sao vừa đạt bằng màu nổi để phân biệt với sao cũ.
class StarRow extends StatelessWidget {
  const StarRow({
    required this.mask,
    this.count = 3,
    this.size = 20,
    this.newMask = 0,
    super.key,
  });

  final int mask;
  final int count;
  final double size;
  final int newMask;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 1),
            child: Icon(
              mask & (1 << i) != 0
                  ? Icons.star_rounded
                  : Icons.star_border_rounded,
              size: size,
              color: mask & (1 << i) != 0
                  ? (newMask & (1 << i) != 0
                        ? AppColors.plus
                        : AppColors.primary)
                  : AppColors.border,
            ),
          ),
      ],
    );
  }
}
