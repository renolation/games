import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/back_title_bar.dart';
import '../../../../core/widgets/game_icon.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../domain/balance.dart';
import '../../domain/entities/weapon.dart';
import '../providers/first_weapon_provider.dart';
import '../widgets/loadout_text.dart';

/// Chọn vũ khí đầu tiên rồi vào đợt 1.
class FirstWeaponScreen extends ConsumerWidget {
  const FirstWeaponScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked = ref.watch(firstWeaponProvider);
    return Scaffold(
      body: MenuLayout(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        children: [
          const BackTitleBar(AppStrings.firstWeaponTitle),
          Text(
            AppStrings.firstWeaponNote(Balance.weaponSlots),
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textMuted, fontSize: 15),
          ),
          const SizedBox(height: 14),
          for (var row = 0; row < WeaponType.values.length; row += 2) ...[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 12,
                children: [
                  for (final type in WeaponType.values.skip(row).take(2))
                    Expanded(
                      child: _WeaponCard(
                        weapon: Weapon(type),
                        isPicked: type == picked,
                        onTap: () =>
                            ref.read(firstWeaponProvider.notifier).pick(type),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          const Spacer(),
          MenuButton(
            label: AppStrings.enterWave(1),
            isPrimary: true,
            height: 64,
            // Bỏ hai màn chọn khỏi lịch sử, để rời ván là về thẳng Trang chủ.
            onPressed: () => unawaited(
              Navigator.pushNamedAndRemoveUntil(
                context,
                AppRoutes.game,
                ModalRoute.withName(AppRoutes.home),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeaponCard extends StatelessWidget {
  const _WeaponCard({
    required this.weapon,
    required this.isPicked,
    required this.onTap,
  });

  final Weapon weapon;
  final bool isPicked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Text line(String text, Color color, double size) => Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(color: color, fontSize: size, height: 1.25),
    );
    return Semantics(
      button: true,
      selected: isPicked,
      child: Material(
        color: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isPicked ? AppColors.primary : AppColors.line,
            width: 3,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 180),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  GameIcon(weapon.type, size: 56),
                  const SizedBox(height: 6),
                  Text(
                    weapon.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  line(weapon.group, AppColors.textMuted, 12),
                  const SizedBox(height: 4),
                  line(
                    AppStrings.weaponInfo(weapon.type.name),
                    AppColors.text,
                    13,
                  ),
                  const SizedBox(height: 4),
                  line(
                    AppStrings.damageAndInterval(
                      weapon.damageText,
                      weapon.intervalText,
                    ),
                    AppColors.textMuted,
                    13,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
