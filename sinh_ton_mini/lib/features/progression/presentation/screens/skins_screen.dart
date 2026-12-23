import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../domain/entities/skin.dart';
import '../providers/progress_notifier.dart';
import '../widgets/player_level_bar.dart';
import '../widgets/skin_preview.dart';
import '../widgets/skin_tile.dart';

class SkinsScreen extends ConsumerStatefulWidget {
  const SkinsScreen({super.key});

  @override
  ConsumerState<SkinsScreen> createState() => _SkinsScreenState();
}

class _SkinsScreenState extends ConsumerState<SkinsScreen> {
  static const _tilesPerRow = 5;

  /// Skin đang xem trước, có thể còn khóa.
  late Skin _previewed = ref.read(progressProvider).skin;

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(progressProvider);
    final level = progress.playerLevel;
    final isUnlocked = _previewed.isUnlockedAt(level.level);
    final isInUse = _previewed == progress.skin;
    return Scaffold(
      body: MenuLayout(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: AppStrings.back,
                icon: const Icon(Icons.arrow_back_ios_new_rounded),
                color: AppColors.text,
              ),
              const Expanded(
                child: Center(child: ScreenTitle(AppStrings.skinsTitle)),
              ),
              // Cân với nút quay lại để tiêu đề nằm đúng giữa.
              const SizedBox(width: 48),
            ],
          ),
          const SizedBox(height: 16),
          PlayerLevelBar(level: level, nextSkin: Skin.nextAfter(level.level)),
          const SizedBox(height: 20),
          SkinPreview(skin: _previewed),
          const SizedBox(height: 16),
          MenuButton(
            label: switch ((isUnlocked, isInUse)) {
              (false, _) => AppStrings.unlocksAtLevel(_previewed.unlockLevel),
              (true, true) => AppStrings.skinInUse,
              (true, false) => AppStrings.useSkin,
            },
            isPrimary: isUnlocked,
            onPressed: isUnlocked && !isInUse
                ? () => ref.read(progressProvider.notifier).useSkin(_previewed)
                : null,
          ),
          const SizedBox(height: 20),
          for (var row = 0; row < Skin.values.length; row += _tilesPerRow) ...[
            if (row > 0) const SizedBox(height: 8),
            Row(
              spacing: 8,
              children: [
                for (final skin in Skin.values.skip(row).take(_tilesPerRow))
                  Expanded(
                    child: SkinTile(
                      skin: skin,
                      isUnlocked: skin.isUnlockedAt(level.level),
                      isInUse: skin == progress.skin,
                      isPreviewed: skin == _previewed,
                      onTap: () => setState(() => _previewed = skin),
                    ),
                  ),
              ],
            ),
          ],
          const Spacer(),
        ],
      ),
    );
  }
}
