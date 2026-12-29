import 'dart:async';

import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_routes.dart';
import '../constants/app_strings.dart';
import '../constants/app_text_styles.dart';
import '../entities/game_resource.dart';
import '../entities/hero_traits.dart';
import '../entities/resource_bag.dart';
import 'game_tap.dart';
import 'hero_figure.dart';
import 'power_tag.dart';
import 'resource_chip.dart';
import 'wave_painter.dart';

/// Những gì thanh trên cần biết về người chơi.
class PlayerSummary {
  const PlayerSummary({
    required this.name,
    required this.level,
    required this.power,
    required this.wallet,
    required this.faceId,
    required this.faceRole,
    required this.faceFaction,
  });

  final String name;
  final int level;
  final int power;
  final ResourceBag wallet;
  final String faceId;
  final HeroRole faceRole;
  final Faction faceFaction;
}

/// Thanh trên của Thành Chính, Trú Địa và Chinh Chiến.
class PlayerHeader extends StatelessWidget {
  const PlayerHeader(this.player, {super.key});

  final PlayerSummary player;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return SizedBox(
      height: top + 70,
      child: CustomPaint(
        painter: const WavePainter(isFlipped: true),
        child: Padding(
          padding: EdgeInsets.fromLTRB(8, top + 4, 8, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              GameTap(
                onTap: () =>
                    unawaited(Navigator.pushNamed(context, AppRoutes.profile)),
                label:
                    '${AppStrings.profile}, ${AppStrings.level(player.level)}',
                child: SizedBox(
                  width: 62,
                  height: 60,
                  child: Stack(
                    children: [
                      Positioned(
                        left: 2,
                        top: 2,
                        child: HeroFace(
                          player.faceId,
                          player.faceRole,
                          player.faceFaction,
                          size: 52,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: _LordLevel(player.level),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 24,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          player.name,
                          style: AppTextStyles.body.copyWith(
                            color: AppColors.paper,
                            fontSize: 17,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    PowerTag(player.power),
                  ],
                ),
              ),
              ResourceChip(GameResource.gold, player.wallet[GameResource.gold]),
              const SizedBox(width: 5),
              ResourceChip(GameResource.jade, player.wallet[GameResource.jade]),
            ],
          ),
        ),
      ),
    );
  }
}

class _LordLevel extends StatelessWidget {
  const _LordLevel(this.level);

  final int level;

  @override
  Widget build(BuildContext context) => Container(
    width: 23,
    height: 23,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.red,
      border: Border.all(color: AppColors.gold, width: 1.5),
    ),
    child: Text(
      '$level',
      textScaler: TextScaler.noScaling,
      style: AppTextStyles.body.copyWith(
        color: const Color(0xFFFFFFFF),
        fontSize: 13,
        height: 1,
      ),
    ),
  );
}
