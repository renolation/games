import 'package:flutter/widgets.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/coach_target.dart';
import '../../../../core/widgets/game_button.dart';
import '../../domain/entities/battle_mission.dart';
import '../../domain/entities/battle_report.dart';
import '../../domain/services/battle_engine.dart';
import '../game/battle_game.dart';

/// Hai thanh chữ trên và dưới trận.
class BattleHudBars extends StatelessWidget {
  const BattleHudBars({
    required this.game,
    required this.mission,
    required this.speed,
    required this.onSpeed,
    required this.onSkip,
    super.key,
  });

  final BattleGame game;
  final BattleMission mission;
  final int speed;
  final VoidCallback onSpeed;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    return ValueListenableBuilder(
      valueListenable: game.hud,
      builder: (_, hud, _) => Column(
        children: [
          IgnorePointer(child: _TopBar(game, mission, hud, padding.top)),
          if (mission.ruleText case final text?) _RuleLine(text),
          const Spacer(),
          DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x0014292A),
                  Color(0xF514292A),
                  Color(0xFF14292A),
                ],
                stops: [0, 0.35, 1],
              ),
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(10, 24, 10, 8 + padding.bottom),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  _Actor(game, hud),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _Upcoming(game, hud.upcoming),
                        const SizedBox(height: 8),
                        _RageBar(hud),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: GameButton(
                                AppStrings.battleSkip,
                                style: GameButtonStyle.teal,
                                isSmall: true,
                                onPressed: onSkip,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: GameButton(
                                AppStrings.battleSpeed(speed),
                                style: GameButtonStyle.gold,
                                isSmall: true,
                                onPressed: onSpeed,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar(this.game, this.mission, this.hud, this.inset);

  final BattleGame game;
  final BattleMission mission;
  final BattleHud hud;
  final double inset;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xF514292A), Color(0xE614292A), Color(0x0014292A)],
        stops: [0, 0.65, 1],
      ),
    ),
    child: Padding(
      padding: EdgeInsets.fromLTRB(10, inset + 4, 10, 16),
      child: Row(
        children: [
          Expanded(child: _Side(game, mission.ally, isEnemy: false)),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                AppStrings.battle,
                style: AppTextStyles.display(
                  30,
                  color: const Color(0xFFF2C462),
                ).copyWith(shadows: AppTextStyles.inkOutline),
              ),
              Text(
                AppStrings.battleRound(hud.round, game.report.maxRounds),
                style: _text,
              ),
            ],
          ),
          Expanded(child: _Side(game, mission.enemy, isEnemy: true)),
        ],
      ),
    ),
  );
}

class _RuleLine extends StatelessWidget {
  const _RuleLine(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
      // Nền tối vì phía sau là cờ và mái thành cùng tông với chữ.
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: const Color(0xB3101C1C),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
          child: Text(
            text,
            maxLines: 2,
            textAlign: TextAlign.center,
            style: _text.copyWith(color: AppColors.textSelected, height: 1.2),
          ),
        ),
      ),
    ),
  );
}

const _text = TextStyle(
  color: AppColors.textOnDark,
  fontSize: 16,
  shadows: AppTextStyles.inkOutline,
);

/// Mặt tướng dẫn đầu, tên và lực chiến của một bên.
class _Side extends StatelessWidget {
  const _Side(this.game, this.side, {required this.isEnemy});

  final BattleGame game;
  final BattleSide side;
  final bool isEnemy;

  @override
  Widget build(BuildContext context) {
    final team = [
      for (final unit in game.report.units)
        if (unit.isEnemy == isEnemy) unit,
    ];
    final leader = team.reduce(
      (a, b) => b.initial.maxHealth > a.initial.maxHealth ? b : a,
    );
    final children = [
      BattleFace(game: game, unit: leader, size: 44),
      const SizedBox(width: 6),
      Expanded(
        child: Column(
          crossAxisAlignment: isEnemy
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            // Tên dài thì thu chữ lại, không cắt và không chạm chữ ở giữa.
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(side.name, maxLines: 1, style: _text),
            ),
            Text(
              formatThousands(side.power),
              maxLines: 1,
              style: _text.copyWith(
                fontSize: 14,
                color: isEnemy ? const Color(0xFFFFB49A) : AppColors.gold,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(width: 6),
    ];
    return Row(
      mainAxisAlignment: isEnemy
          ? MainAxisAlignment.end
          : MainAxisAlignment.start,
      children: isEnemy ? children.reversed.toList() : children,
    );
  }
}

/// Mặt tướng trong khung tròn, viền xanh là ta, viền đỏ là địch.
class BattleFace extends StatelessWidget {
  const BattleFace({
    required this.game,
    required this.unit,
    required this.size,
    super.key,
  });

  final BattleGame game;
  final BattleUnit unit;
  final double size;

  @override
  Widget build(BuildContext context) {
    final hero = unit.member.hero;
    return Container(
      width: size,
      height: size,
      foregroundDecoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: unit.isEnemy
              ? const Color(0xFFD2452F)
              : const Color(0xFF6FA7C9),
          width: 2,
        ),
      ),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.faction(hero.faction),
        boxShadow: const [BoxShadow(color: AppColors.ink, spreadRadius: 2)],
      ),
      clipBehavior: Clip.antiAlias,
      child: Transform.flip(
        flipX: unit.isEnemy,
        child: RawImage(
          image: game.art.faceOf(hero),
          fit: BoxFit.cover,
          filterQuality: FilterQuality.medium,
        ),
      ),
    );
  }
}

class _Actor extends StatelessWidget {
  const _Actor(this.game, this.hud);

  final BattleGame game;
  final BattleHud hud;

  @override
  Widget build(BuildContext context) {
    final unit = game.report.units[hud.unit];
    return SizedBox(
      width: 108,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          BattleFace(game: game, unit: unit, size: 88),
          const SizedBox(height: 4),
          FittedBox(
            child: Text(
              unit.member.hero.name,
              maxLines: 1,
              style: AppTextStyles.display(
                22,
                color: AppColors.textOnDark,
              ).copyWith(shadows: AppTextStyles.inkOutline),
            ),
          ),
        ],
      ),
    );
  }
}

class _Upcoming extends StatelessWidget {
  const _Upcoming(this.game, this.units);

  final BattleGame game;
  final List<int> units;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 38,
    child: Row(
      children: [
        for (final unit in units)
          Padding(
            padding: const EdgeInsets.only(left: 2, right: 10),
            child: BattleFace(
              game: game,
              unit: game.report.units[unit],
              size: 34,
            ),
          ),
      ],
    ),
  );
}

class _RageBar extends StatelessWidget {
  const _RageBar(this.hud);

  final BattleHud hud;

  @override
  Widget build(BuildContext context) {
    final rage = hud.vitals.rage;
    final isFull = rage >= BattleEngine.maxRage;
    return CoachTarget(
      'battle.rage',
      child: Column(
        children: [
          Row(
            children: [
              Text(
                AppStrings.battleRage(rage.round()),
                style: _text.copyWith(color: const Color(0xFFFFC48A)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  hud.move ?? AppStrings.battleBasic,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppTextStyles.display(
                    18,
                    color: AppColors.textSelected,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Container(
            height: 12,
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              color: const Color(0xFF0A0C0E),
              border: Border.all(color: const Color(0xFFC98F3E)),
            ),
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: (rage / BattleEngine.maxRage).clamp(0, 1),
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: isFull
                        ? const [Color(0xFFFFF3A0), Color(0xFFFF8A2E)]
                        : const [Color(0xFFFFE09A), Color(0xFFC77A24)],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dòng nhắc trong lúc diễn ultimate kín màn hình.
class BattleFilmHint extends StatelessWidget {
  const BattleFilmHint({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Align(
      alignment: Alignment.bottomCenter,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: 14 + MediaQuery.paddingOf(context).bottom,
        ),
        child: Text(
          AppStrings.battleSkipFilm,
          style: _text.copyWith(color: const Color(0xCCFFF3D6)),
        ),
      ),
    ),
  );
}
