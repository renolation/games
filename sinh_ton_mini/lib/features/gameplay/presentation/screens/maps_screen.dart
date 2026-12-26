import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/widgets/back_title_bar.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/star_row.dart';
import '../../../progression/presentation/providers/progress_notifier.dart';
import '../../domain/balance.dart';
import '../../gameplay_di.dart';
import '../providers/resume_request_provider.dart';
import '../providers/selected_map_provider.dart';

/// Chọn bản đồ Phiêu lưu trước khi chọn nhân vật. Bản đồ mở dần khi hạ trùm
/// bản đồ trước.
class MapsScreen extends ConsumerStatefulWidget {
  const MapsScreen({super.key});

  @override
  ConsumerState<MapsScreen> createState() => _MapsScreenState();
}

class _MapsScreenState extends ConsumerState<MapsScreen> {
  /// Bản đồ đang chọn. Bắt đầu từ lựa chọn lần trước nếu còn mở, không thì
  /// bản đồ 1.
  late int _picked = _initialPick();

  int _initialPick() {
    final last = ref.read(selectedMapProvider);
    final unlocked = ref.read(progressProvider).adventure;
    return unlocked.isUnlocked(last) ? last : 0;
  }

  void _goOn() {
    // Bắt đầu ván mới: bỏ mọi ý định chơi tiếp ván cũ.
    ref.read(resumeRequestProvider.notifier).clear();
    ref.read(selectedMapProvider.notifier).pick(_picked);
    unawaited(Navigator.pushNamed(context, AppRoutes.characters));
  }

  void _resume() {
    ref.read(resumeRequestProvider.notifier).request();
    // Vào thẳng ván như khi bắt đầu mới: xoá các màn chọn, chỉ còn Trang chủ
    // dưới màn chơi, để "Trang chủ" ở màn kết quả về đúng chỗ.
    unawaited(
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.game,
        ModalRoute.withName(AppRoutes.home),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final adventure = progress.adventure;
    final saved = ref.watch(checkpointRepositoryProvider).current;
    return Scaffold(
      body: MenuLayout(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          const BackTitleBar(AppStrings.mapsTitle),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.star_rounded,
                color: AppColors.primary,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                AppStrings.starsTotal(
                  progress.totalStars,
                  Balance.mapCount * Balance.mapStarCount,
                ),
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (saved != null) ...[
            MenuButton(
              label: AppStrings.resumeRun(saved.wave),
              subtitle: AppStrings.resumeRunSubtitle(
                AppStrings.mapName(saved.mapIndex),
              ),
              isPrimary: true,
              height: 64,
              onPressed: _resume,
            ),
            const SizedBox(height: 14),
          ],
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.asset(
              Balance.sceneAssets[_picked],
              height: 120,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(height: 14),
          for (var index = 0; index < Balance.mapCount; index++) ...[
            if (index > 0) const SizedBox(height: 10),
            Stack(
              alignment: Alignment.centerRight,
              children: [
                MenuButton(
                  label: AppStrings.mapName(index),
                  subtitle: adventure.isUnlocked(index)
                      ? AppStrings.mapCaption(index + 1)
                      : AppStrings.mapLockedHint(index),
                  isPrimary: _picked == index,
                  height: 72,
                  onPressed: adventure.isUnlocked(index)
                      ? () => setState(() => _picked = index)
                      : null,
                ),
                if (adventure.isUnlocked(index))
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: StarRow(mask: progress.starsMaskOf(index), size: 18),
                  ),
              ],
            ),
          ],
          const Spacer(),
          const SizedBox(height: 16),
          MenuButton(
            label: AppStrings.nextPickCharacter,
            isPrimary: true,
            height: 64,
            onPressed: _goOn,
          ),
        ],
      ),
    );
  }
}
