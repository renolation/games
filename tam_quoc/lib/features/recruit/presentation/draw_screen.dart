import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/entities/hero_traits.dart';
import '../../../core/settings/game_settings.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../battle/domain/entities/hero_profile.dart';
import '../recruit_di.dart';
import 'recruit_actions.dart';

/// Kết quả một lượt rút: lật từng thẻ hoặc mở hết. Tướng đã vào đội từ lúc rút,
/// thoát giữa chừng cũng không mất.
class DrawScreen extends ConsumerStatefulWidget {
  const DrawScreen(this.drawn, {super.key});

  final DrawnHeroes drawn;

  @override
  ConsumerState<DrawScreen> createState() => _DrawScreenState();
}

class _DrawScreenState extends ConsumerState<DrawScreen> {
  final _opened = <int>{};

  List<HeroProfile> get _heroes {
    final all = ref.read(heroesProvider);
    return [for (final id in widget.drawn.heroes) all[id]!];
  }

  bool get _isAllOpen => _opened.length == widget.drawn.heroes.length;

  void _open(Iterable<int> cards) {
    final fresh = cards.where((index) => !_opened.contains(index)).toList();
    if (fresh.isEmpty) return;
    final hasSsr = fresh.any((index) => _heroes[index].rarity == Rarity.ssr);
    ref
        .read(gameAudioProvider)
        .play(hasSsr ? SoundEffect.victory : SoundEffect.reward);
    if (hasSsr) ref.read(hapticsProvider)();
    setState(() => _opened.addAll(fresh));
  }

  @override
  Widget build(BuildContext context) {
    final heroes = _heroes;
    final best = heroes.reduce(
      (a, b) => b.rarity.index < a.rarity.index ? b : a,
    );
    final left = ref
        .watch(recruiterProvider)
        .drawsUntilSsr(ref.watch(recruitProvider));
    final count = heroes.length;
    return GameScaffold(
      background: GameBackground.night,
      header: const ScreenTitleBar(
        AppStrings.recruitResult,
        trailing: [
          MoneyChips([GameResource.recruitOrder, GameResource.jade]),
        ],
      ),
      body: Column(
        children: [
          const SizedBox(height: 6),
          Text(
            _isAllOpen
                ? AppStrings.recruitGot(best.name)
                : AppStrings.recruitTapToFlip,
            style: AppTextStyles.display(
              32,
              color: AppColors.textSelected,
            ).copyWith(shadows: AppTextStyles.inkOutline),
          ),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: SizedBox(
                  width: 370,
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 12,
                    children: [
                      for (final (index, hero) in heroes.indexed)
                        _Card(
                          hero,
                          isOpen: _opened.contains(index),
                          scale: count == 1 ? 2 : 1,
                          onTap: () => _open([index]),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Text(
            '${AppStrings.recruitPity(left)}\n${AppStrings.recruitDuplicates}',
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(
              color: AppColors.textOnDark,
              fontSize: 17,
              shadows: AppTextStyles.inkOutline,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: _isAllOpen
                  ? [
                      GameButton(
                        count == 1
                            ? AppStrings.recruitOne
                            : AppStrings.recruitTen,
                        subtitle: AppStrings.recruitOrders(count),
                        width: 160,
                        onPressed: () => unawaited(
                          drawHeroes(
                            context,
                            ref,
                            widget.drawn.stand,
                            count,
                            replacesScreen: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      CoachTarget(
                        'draw.done',
                        child: GameButton(
                          AppStrings.done,
                          style: GameButtonStyle.teal,
                          width: 140,
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ]
                  : [
                      CoachTarget(
                        'draw.open',
                        child: GameButton(
                          AppStrings.recruitFlipAll,
                          style: GameButtonStyle.gold,
                          width: 170,
                          onPressed: () => _open(Iterable.generate(count)),
                        ),
                      ),
                    ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card(
    this.hero, {
    required this.isOpen,
    required this.scale,
    required this.onTap,
  });

  final HeroProfile hero;
  final bool isOpen;
  final double scale;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: isOpen ? null : onTap,
    label: isOpen
        ? '${hero.name}, ${AppStrings.rarity(hero.rarity)}'
        : AppStrings.recruitCard,
    child: TweenAnimationBuilder(
      tween: Tween<double>(end: isOpen ? 1 : 0),
      duration: const Duration(milliseconds: 260),
      builder: (_, turn, _) {
        // Nửa đầu úp mặt sau vào, nửa sau lật mặt trước ra.
        final showsFace = turn > 0.5;
        return Transform.scale(
          scaleX: ((turn - 0.5).abs() * 2).clamp(0.02, 1),
          child: SizedBox(
            width: 84 * scale,
            height: 122 * scale,
            child: showsFace ? _Face(hero, scale) : const _Back(),
          ),
        );
      },
    ),
  );
}

class _Back extends StatelessWidget {
  const _Back();

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(5),
      border: Border.all(color: AppColors.paperOrnament, width: 3),
      gradient: const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF7D2A20), Color(0xFF2A1210)],
      ),
    ),
    child: Container(
      margin: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.gold, width: 1.5),
      ),
      child: const Center(child: GameIconView(GameIcon.recruitOrder, size: 40)),
    ),
  );
}

class _Face extends StatelessWidget {
  const _Face(this.hero, this.scale);

  final HeroProfile hero;
  final double scale;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.rarity(hero.rarity);
    final glows = hero.rarity.index <= Rarity.sr.index;
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: [
          if (glows)
            BoxShadow(
              color: Color.lerp(color, const Color(0xFFFFC060), 0.5)!,
              blurRadius: hero.rarity == Rarity.ssr ? 18 : 9,
              spreadRadius: 1,
            ),
        ],
      ),
      child: Container(
        clipBehavior: Clip.hardEdge,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [color, const Color(0xFF1B1512)],
          ),
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: Color.lerp(color, const Color(0xFFFFFFFF), 0.25)!,
            width: 3,
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              top: 14 * scale,
              bottom: 22,
              left: 4,
              right: 4,
              child: HeroFigure(hero.id, hero.role),
            ),
            Positioned(
              left: 5,
              top: 4,
              child: Text(
                AppStrings.rarity(hero.rarity),
                style: AppTextStyles.display(
                  scale > 1 ? 24 : 15,
                  color: AppColors.textOnDark,
                ).copyWith(shadows: AppTextStyles.inkOutline),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Container(
                color: const Color(0xDB141210),
                padding: const EdgeInsets.fromLTRB(4, 3, 4, 5),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    hero.name,
                    style: AppTextStyles.body.copyWith(
                      color: const Color(0xFFFFFFFF),
                      fontSize: scale > 1 ? 22 : 15,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
