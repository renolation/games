import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/account_strings.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/core_di.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_popup.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../../../core/widgets/game_toast.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../battle/battle_di.dart';
import '../../account_controller.dart';
import '../../domain/entities/character.dart';
import '../../domain/entities/save_clash.dart';
import '../account_labels.dart';

/// Hỏi người chơi giữ bản nào. Trả về true khi đã chọn xong; đóng cửa sổ thì
/// không có gì thay đổi và lần đồng bộ sau hỏi lại.
Future<bool> askSaveClash(BuildContext context, WidgetRef ref) async {
  final account = ref.read(accountProvider.notifier);
  while (context.mounted) {
    final clash = ref.read(accountProvider).clash;
    if (clash == null) return true;
    final keepsLocal = await _showClash(context, clash);
    if (keepsLocal == null) {
      account.dismissClash();
      return false;
    }
    final result = await account.resolveClash(keepsLocal: keepsLocal);
    if (!context.mounted) return false;
    // Server vừa đổi thêm lần nữa: hỏi lại với bản mới.
    if (result == AccountResult.clash) continue;
    final problem = problemText(result);
    showGameToast(context, problem ?? AccountStrings.clashDone);
    if (problem != null) account.dismissClash();
    return result == AccountResult.done;
  }
  return false;
}

Future<bool?> _showClash(BuildContext context, SaveClash clash) async {
  // Chọn sẵn bản chơi sau, người chơi vẫn phải bấm nút.
  final choice = ValueNotifier(
    !clash.remote.character.playedAt.isAfter(clash.local.playedAt),
  );
  final picked = await showGamePopup<bool>(
    context,
    title: AccountStrings.clashTitle,
    builder: (_) => ValueListenableBuilder(
      valueListenable: choice,
      builder: (_, keepsLocal, _) => Column(
        children: [
          Text(
            AccountStrings.clashText,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(fontSize: 18),
          ),
          const SizedBox(height: 14),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 10,
              children: [
                Expanded(
                  child: _Side(
                    AccountStrings.onDevice,
                    clash.local,
                    isSelected: keepsLocal,
                    onTap: () => choice.value = true,
                  ),
                ),
                Expanded(
                  child: _Side(
                    AccountStrings.onServer,
                    clash.remote.character,
                    isSelected: !keepsLocal,
                    onTap: () => choice.value = false,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            keepsLocal ? AccountStrings.serverKept : AccountStrings.deviceKept,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(color: AppColors.red),
          ),
        ],
      ),
    ),
    actions: (context) => [
      GameButton(
        AccountStrings.useThis,
        width: 190,
        onPressed: () => Navigator.pop(context, choice.value),
      ),
    ],
  );
  // Cửa sổ còn đang mờ dần nên chưa bỏ được ngay.
  unawaited(Future<void>.delayed(const Duration(seconds: 1), choice.dispose));
  return picked;
}

class _Side extends ConsumerWidget {
  const _Side(
    this.title,
    this.character, {
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final Character character;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) => GameTap(
    onTap: onTap,
    selected: isSelected,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFE3D6B4),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: isSelected ? AppColors.alert : AppColors.paperOrnament,
          width: 3,
        ),
      ),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.display(20),
          ),
          const SizedBox(height: 8),
          CharacterFace(character, size: 56),
          const SizedBox(height: 8),
          for (final line in [
            AccountStrings.levelAndStage(
              character.level,
              stageText(character.stage),
            ),
            AccountStrings.heroes(character.heroes),
            timeText(character.playedAt, now: ref.read(clockProvider)()),
          ])
            Text(
              line,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(fontSize: 17),
            ),
        ],
      ),
    ),
  );
}

/// Ảnh của nhân vật; tướng lạ thì lấy tướng đầu tiên.
class CharacterFace extends ConsumerWidget {
  const CharacterFace(this.character, {required this.size, super.key});

  final Character character;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heroes = ref.watch(heroesProvider);
    final hero = heroes[character.faceId] ?? heroes.values.first;
    return HeroFace(hero.id, hero.role, hero.faction, size: size);
  }
}
