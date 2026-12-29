import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../constants/app_text_styles.dart';
import '../core_di.dart';
import '../entities/hero_traits.dart';
import 'star_row.dart';
import 'trait_tag.dart';

/// Hình toàn thân của tướng, chân chạm đáy khung.
class HeroFigure extends ConsumerWidget {
  const HeroFigure(
    this.heroId,
    this.role, {
    this.height,
    this.isFlipped = false,
    super.key,
  });

  final String heroId;
  final HeroRole role;
  final double? height;
  final bool isFlipped;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Transform.flip(
    flipX: isFlipped,
    child: Image.asset(
      ref.watch(heroArtProvider).bodyOf(heroId, role),
      height: height,
      fit: BoxFit.contain,
      alignment: Alignment.bottomCenter,
      excludeFromSemantics: true,
      filterQuality: FilterQuality.medium,
    ),
  );
}

/// Mặt tướng trong khung tròn, nền theo phe.
class HeroFace extends ConsumerWidget {
  const HeroFace(
    this.heroId,
    this.role,
    this.faction, {
    this.size = 48,
    this.isSelected = false,
    super.key,
  });

  final String heroId;
  final HeroRole role;
  final Faction faction;
  final double size;
  final bool isSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    width: size,
    height: size,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: AppColors.faction(faction),
      boxShadow: const [BoxShadow(color: AppColors.ink, spreadRadius: 2)],
    ),
    foregroundDecoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(
        color: isSelected ? AppColors.star : AppColors.gold,
        width: isSelected ? 4 : 2,
      ),
    ),
    child: Image.asset(
      ref.watch(heroArtProvider).faceOf(heroId, role),
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      filterQuality: FilterQuality.medium,
    ),
  );
}

/// Thẻ tướng trong danh sách: hình, bậc, cấp, sao, tên.
class HeroCard extends StatelessWidget {
  const HeroCard({
    required this.heroId,
    required this.name,
    required this.faction,
    required this.role,
    required this.rarity,
    this.level,
    this.stars = 0,
    this.isInTeam = false,
    this.isDimmed = false,
    this.height = 138,
    super.key,
  });

  final String heroId;
  final String name;
  final Faction faction;
  final HeroRole role;
  final Rarity rarity;

  /// Null khi chưa có tướng.
  final int? level;
  final int stars;
  final bool isInTeam;
  final bool isDimmed;
  final double height;

  @override
  Widget build(BuildContext context) => Opacity(
    opacity: isDimmed ? 0.55 : 1,
    child: Container(
      height: height,
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: AppColors.ink, width: 2),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [AppColors.faction(faction), const Color(0xFF1B2423)],
        ),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(3),
        border: Border.all(color: AppColors.gold, width: 2, strokeAlign: -2),
      ),
      child: Stack(
        children: [
          Positioned(
            left: 2,
            right: 2,
            top: 18,
            bottom: 16,
            child: HeroFigure(heroId, role),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(3, 12, 3, 4),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00141210), Color(0xEB141210)],
                  stops: [0, 0.45],
                ),
              ),
              child: Column(
                children: [
                  if (stars > 0) StarRow(stars, size: 13),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      name,
                      maxLines: 1,
                      style: AppTextStyles.body.copyWith(
                        color: const Color(0xFFFFFFFF),
                        fontSize: 15,
                        height: 1.15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(left: 4, top: 4, child: TraitTag.rarity(rarity)),
          if (level case final level?)
            Positioned(right: 4, top: 4, child: LevelBadge(level)),
          if (isInTeam) const Positioned(right: 0, top: 66, child: _TeamTag()),
        ],
      ),
    ),
  );
}

/// Số cấp trong vòng mực.
class LevelBadge extends StatelessWidget {
  const LevelBadge(this.level, {super.key});

  final int level;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
    alignment: Alignment.center,
    decoration: const BoxDecoration(
      color: AppColors.ink,
      shape: BoxShape.circle,
    ),
    child: Text(
      '$level',
      textScaler: TextScaler.noScaling,
      style: AppTextStyles.body.copyWith(
        color: const Color(0xFFFFFFFF),
        fontSize: level > 99 ? 11 : 14,
        height: 1.1,
      ),
    ),
  );
}

class _TeamTag extends StatelessWidget {
  const _TeamTag();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
    decoration: BoxDecoration(
      color: AppColors.red,
      border: Border.all(color: AppColors.ink, width: 1.5),
    ),
    child: Text(
      AppStrings.inTeam,
      style: AppTextStyles.body.copyWith(
        color: const Color(0xFFFFFFFF),
        fontSize: 13,
        height: 1.2,
      ),
    ),
  );
}
