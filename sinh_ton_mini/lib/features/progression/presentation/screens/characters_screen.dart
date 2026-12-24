import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/back_title_bar.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../domain/entities/skin.dart';
import '../providers/progress_notifier.dart';
import '../widgets/character_preview.dart';
import '../widgets/character_tile.dart';

/// Chọn nhân vật trước mỗi ván.
class CharactersScreen extends ConsumerStatefulWidget {
  const CharactersScreen({super.key});

  @override
  ConsumerState<CharactersScreen> createState() => _CharactersScreenState();
}

class _CharactersScreenState extends ConsumerState<CharactersScreen> {
  static const _tilesPerRow = 5;

  /// Nhân vật đang xem, có thể còn khóa. Chỉ lưu lại khi bấm đi tiếp.
  late Skin _picked = ref.read(progressProvider).skin;

  void _goOn() {
    ref.read(progressProvider.notifier).useSkin(_picked);
    unawaited(Navigator.pushNamed(context, AppRoutes.weapons));
  }

  @override
  Widget build(BuildContext context) {
    final level = ref.watch(
      progressProvider.select((progress) => progress.playerLevel.level),
    );
    final isUnlocked = _picked.isUnlockedAt(level);
    return Scaffold(
      body: MenuLayout(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          const BackTitleBar(AppStrings.charactersTitle),
          const SizedBox(height: 12),
          CharacterPreview(skin: _picked),
          const SizedBox(height: 18),
          for (var row = 0; row < Skin.values.length; row += _tilesPerRow) ...[
            if (row > 0) const SizedBox(height: 8),
            Row(
              spacing: 8,
              children: [
                for (final skin in Skin.values.skip(row).take(_tilesPerRow))
                  Expanded(
                    child: CharacterTile(
                      skin: skin,
                      isUnlocked: skin.isUnlockedAt(level),
                      isPicked: skin == _picked,
                      onTap: () => setState(() => _picked = skin),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Text(
            Skin.nextAfter(level) == null
                ? AppStrings.allCharactersUnlocked(level)
                : AppStrings.playToUnlock(level),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 14),
          ),
          const Spacer(),
          const SizedBox(height: 16),
          MenuButton(
            label: isUnlocked
                ? AppStrings.nextPickWeapon
                : AppStrings.unlocksAtLevel(_picked.unlockLevel),
            isPrimary: isUnlocked,
            height: 64,
            onPressed: isUnlocked ? _goOn : null,
          ),
        ],
      ),
    );
  }
}
