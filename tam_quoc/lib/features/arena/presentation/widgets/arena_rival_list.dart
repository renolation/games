import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/coach_target.dart';
import '../../../../core/widgets/game_button.dart';
import '../../../../core/widgets/game_toast.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../../core/widgets/paper_row.dart';
import '../../arena_di.dart';
import '../../domain/entities/arena.dart';
import '../../domain/services/arena_rivals.dart';

/// Ba đối thủ để chọn, dễ nhất ở trên.
class ArenaRivalList extends ConsumerWidget {
  const ArenaRivalList(this.season, {super.key});

  final ArenaSeason season;

  void _fight(BuildContext context, WidgetRef ref, int seat) {
    final mission = ref.read(arenaControllerProvider).missionAgainst(seat);
    if (mission == null) {
      return showGameToast(context, AppStrings.noTurnsLeft);
    }
    unawaited(
      Navigator.pushNamed(context, AppRoutes.battle, arguments: mission),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rivals = ref.watch(arenaRivalsProvider);
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        for (final (index, rank) in rivals.ranksFor(season).indexed)
          _RivalRow(
            rank: rank,
            rival: rivals.build(season, season.seatAt(rank)),
            isFirst: index == 0,
            onFight: () => _fight(context, ref, season.seatAt(rank)),
          ),
        const SizedBox(height: 12),
        Text(
          AppStrings.arenaRule,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _RivalRow extends StatelessWidget {
  const _RivalRow({
    required this.rank,
    required this.rival,
    required this.isFirst,
    required this.onFight,
  });

  final int rank;
  final ArenaRival rival;
  final bool isFirst;
  final VoidCallback onFight;

  @override
  Widget build(BuildContext context) {
    final button = GameButton(
      AppStrings.fight,
      isSmall: true,
      width: 80,
      onPressed: onFight,
    );
    return PaperRow(
      child: Column(
        children: [
          Row(
            children: [
              SizedBox(
                width: 40,
                child: Text(
                  '$rank',
                  style: AppTextStyles.display(24, color: AppColors.red),
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      rival.name,
                      style: AppTextStyles.body.copyWith(fontSize: 19),
                    ),
                    Text(
                      '${AppStrings.power} ${formatThousands(rival.power)}',
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              isFirst ? CoachTarget('arena.fight', child: button) : button,
            ],
          ),
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.only(left: 42),
            child: Row(
              children: [
                for (final member in rival.members)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: HeroFace(
                      member.hero.id,
                      member.hero.role,
                      member.hero.faction,
                      size: 36,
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
