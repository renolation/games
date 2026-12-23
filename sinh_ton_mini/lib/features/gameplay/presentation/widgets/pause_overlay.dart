import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/screen_title.dart';
import '../providers/run_notifier.dart';

class PauseOverlay extends ConsumerWidget {
  const PauseOverlay({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(runProvider.notifier);
    return ColoredBox(
      color: AppColors.overlayScrim,
      child: MenuLayout(
        children: [
          const Spacer(),
          const ScreenTitle(AppStrings.paused),
          const SizedBox(height: 56),
          MenuButton(
            label: AppStrings.resume,
            isPrimary: true,
            onPressed: notifier.resume,
          ),
          const SizedBox(height: 20),
          // Mở chồng lên màn chơi: đóng Cài đặt là về đúng ván đang dừng.
          MenuButton(
            label: AppStrings.settings,
            onPressed: () => Navigator.pushNamed(context, AppRoutes.settings),
          ),
          const SizedBox(height: 20),
          MenuButton(label: AppStrings.abandonRun, onPressed: notifier.abandon),
          const Spacer(flex: 2),
        ],
      ),
    );
  }
}
