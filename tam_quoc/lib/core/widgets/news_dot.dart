import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';

/// Chấm đỏ báo có việc mới. Nhãn cho trình đọc màn hình do nút bọc ngoài ghi.
class NewsDot extends StatelessWidget {
  const NewsDot({super.key});

  @override
  Widget build(BuildContext context) => Container(
    width: 17,
    height: 17,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.alert,
      border: Border.all(color: AppColors.paper, width: 1.5),
    ),
    child: const Text(
      '!',
      textScaler: TextScaler.noScaling,
      style: TextStyle(
        color: Color(0xFFFFFFFF),
        fontSize: 11,
        height: 1,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}
