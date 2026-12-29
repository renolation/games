import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/entities/hero_traits.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/paper_panel.dart';

/// Lời mở đầu ba đoạn, chỉ hiện cho người mới.
class PrologueScreen extends StatefulWidget {
  const PrologueScreen({super.key});

  @override
  State<PrologueScreen> createState() => _PrologueScreenState();
}

class _PrologueScreenState extends State<PrologueScreen> {
  static const _scenes = [
    (
      background: GameBackground.mountain,
      cast: [('truong_giac', HeroRole.strategist)],
    ),
    (
      background: GameBackground.battlefield,
      cast: [
        ('truong_lieu', HeroRole.attacker),
        ('ha_hau_don', HeroRole.guardian),
        ('ton_sach', HeroRole.attacker),
      ],
    ),
    (
      background: GameBackground.city,
      cast: [
        ('truong_phi', HeroRole.guardian),
        ('quan_vu', HeroRole.attacker),
        ('trieu_van', HeroRole.attacker),
      ],
    ),
  ];

  int _page = 0;

  void _leave() =>
      unawaited(Navigator.pushReplacementNamed(context, AppRoutes.naming));

  @override
  Widget build(BuildContext context) {
    final scene = _scenes[_page];
    final isLast = _page == _scenes.length - 1;
    return PopScope(
      canPop: false,
      child: GameScaffold(
        key: ValueKey(_page),
        background: scene.background,
        shade: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x40140E08), Color(0xB3140E08)],
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.fromLTRB(16, 60, 16, 12),
          child: Column(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final (id, role) in scene.cast)
                      Expanded(child: HeroFigure(id, role, height: 330)),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                child: Text(
                  AppStrings.prologue[_page],
                  style: AppTextStyles.body.copyWith(fontSize: 20, height: 1.4),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  GameTap(
                    onTap: _leave,
                    child: SizedBox(
                      width: 100,
                      height: 48,
                      child: Center(
                        child: Text(
                          AppStrings.skip,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.textOnDark,
                            fontSize: 19,
                            decoration: TextDecoration.underline,
                            decorationColor: AppColors.textOnDark,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _scenes.length; i++)
                          Container(
                            width: 12,
                            height: 12,
                            margin: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i == _page
                                  ? const Color(0xFFF0C36A)
                                  : null,
                              border: Border.all(
                                color: AppColors.gold,
                                width: 2,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  GameButton(
                    isLast ? AppStrings.naming : AppStrings.next,
                    width: 130,
                    onPressed: isLast ? _leave : () => setState(() => _page++),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
