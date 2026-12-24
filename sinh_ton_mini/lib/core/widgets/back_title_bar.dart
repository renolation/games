import 'package:material_ui/material_ui.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import 'screen_title.dart';

/// Tiêu đề giữa màn kèm nút quay lại.
class BackTitleBar extends StatelessWidget {
  const BackTitleBar(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.pop(context),
          tooltip: AppStrings.back,
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          color: AppColors.text,
        ),
        Expanded(child: Center(child: ScreenTitle(title, fontSize: 24))),
        // Cân với nút quay lại để tiêu đề nằm đúng giữa.
        const SizedBox(width: 48),
      ],
    );
  }
}
