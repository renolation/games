import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/back_title_bar.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../progression/presentation/providers/progress_notifier.dart';
import '../../domain/balance.dart';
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
    ref.read(selectedMapProvider.notifier).pick(_picked);
    unawaited(Navigator.pushNamed(context, AppRoutes.characters));
  }

  @override
  Widget build(BuildContext context) {
    final adventure = ref.watch(
      progressProvider.select((progress) => progress.adventure),
    );
    return Scaffold(
      body: MenuLayout(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          const BackTitleBar(AppStrings.mapsTitle),
          const SizedBox(height: 12),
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
