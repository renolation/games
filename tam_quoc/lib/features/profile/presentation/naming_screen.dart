import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../battle/battle_di.dart';
import '../domain/entities/player_name.dart';
import '../profile_di.dart';

/// Đặt tên và chọn ảnh lần đầu, ngay sau lời mở đầu.
class NamingScreen extends ConsumerStatefulWidget {
  const NamingScreen({super.key});

  @override
  ConsumerState<NamingScreen> createState() => _NamingScreenState();
}

class _NamingScreenState extends ConsumerState<NamingScreen> {
  static const _faces = [
    'trieu_van',
    'tieu_kieu',
    'truong_phi',
    'chan_mat',
    'hoang_trung',
    'quach_gia',
  ];

  final _name = TextEditingController(text: AppStrings.suggestedNames.first);
  int _suggestion = 0;
  String _face = _faces.first;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _suggest() {
    _suggestion = (_suggestion + 1) % AppStrings.suggestedNames.length;
    _name.text = AppStrings.suggestedNames[_suggestion];
  }

  void _enter() {
    ref
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.update(
            profileSlice,
            (profile) =>
                profile.copyWith(name: _name.text.trim(), faceId: _face),
          ),
        );
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final heroes = ref.watch(heroesProvider);
    return PopScope(
      canPop: false,
      child: GameScaffold(
        background: GameBackground.city,
        shade: const BoxDecoration(color: Color(0xA60A0E10)),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 22),
              child: Column(
                children: [
                  Text(
                    AppStrings.naming,
                    style: AppTextStyles.display(30, color: AppColors.red),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppStrings.namingHint,
                    style: AppTextStyles.body.copyWith(fontSize: 18),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: NameField(_name)),
                      const SizedBox(width: 8),
                      GameButton(
                        AppStrings.change,
                        style: GameButtonStyle.teal,
                        width: 78,
                        onPressed: _suggest,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(AppStrings.pickFace, style: AppTextStyles.display(21)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 14,
                    runSpacing: 12,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final hero in _faces.map((id) => heroes[id]!))
                        GameTap(
                          onTap: () => setState(() => _face = hero.id),
                          selected: hero.id == _face,
                          label: hero.name,
                          child: HeroFace(
                            hero.id,
                            hero.role,
                            hero.faction,
                            size: 84,
                            isSelected: hero.id == _face,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    AppStrings.changeLater,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 14),
                  ListenableBuilder(
                    listenable: _name,
                    builder: (_, _) => GameButton(
                      AppStrings.enterCity,
                      width: 190,
                      onPressed: PlayerName.isValid(_name.text) ? _enter : null,
                    ),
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

/// Ô nhập tên kèm dòng báo hợp lệ và số chữ.
class NameField extends StatelessWidget {
  const NameField(this.controller, {super.key});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Material(
        type: MaterialType.transparency,
        child: TextField(
          controller: controller,
          maxLines: 1,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.words,
          inputFormatters: [
            LengthLimitingTextInputFormatter(PlayerName.maxLength),
          ],
          cursorColor: AppColors.red,
          style: AppTextStyles.body.copyWith(fontSize: 21),
          decoration: const InputDecoration(
            isDense: true,
            filled: true,
            fillColor: Color(0xFFFBF4DF),
            contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.zero,
              borderSide: BorderSide(color: AppColors.ink, width: 2),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.zero,
              borderSide: BorderSide(color: AppColors.red, width: 2),
            ),
          ),
        ),
      ),
      ListenableBuilder(
        listenable: controller,
        builder: (_, _) {
          final isValid = PlayerName.isValid(controller.text);
          return Text(
            isValid ? AppStrings.nameValid : AppStrings.nameTooShort,
            style: AppTextStyles.body.copyWith(
              color: isValid ? AppColors.good : AppColors.red,
              fontSize: 14,
            ),
          );
        },
      ),
    ],
  );
}
