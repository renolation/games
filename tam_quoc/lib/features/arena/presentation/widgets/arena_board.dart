import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/hero_figure.dart';
import '../../../battle/domain/entities/lineup.dart';
import '../../../heroes/heroes_di.dart';
import '../../../profile/profile_di.dart';
import '../../arena_di.dart';
import '../../domain/entities/arena.dart';

/// Bảng xếp hạng của mùa, mở ra ở đúng chỗ người chơi đang đứng.
class ArenaBoard extends ConsumerStatefulWidget {
  const ArenaBoard(this.season, {super.key});

  final ArenaSeason season;

  @override
  ConsumerState<ArenaBoard> createState() => _ArenaBoardState();
}

class _ArenaBoardState extends ConsumerState<ArenaBoard> {
  static const _rowHeight = 54.0;

  late final _scroll = ScrollController(
    initialScrollOffset: ((widget.season.rank - 4) * _rowHeight).clamp(
      0,
      double.infinity,
    ),
  );

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final season = widget.season;
    final rivals = ref.watch(arenaRivalsProvider);
    final player = ref.watch(playerSummaryProvider);
    final power = ref.watch(squadProvider(LineupKind.arena)).power;
    return ListView.builder(
      controller: _scroll,
      padding: EdgeInsets.zero,
      itemExtent: _rowHeight,
      itemCount: season.board.length,
      itemBuilder: (_, index) {
        final seat = season.board[index];
        if (seat == ArenaSeason.player) {
          return _Row(
            rank: index + 1,
            face: HeroFace(
              player.faceId,
              player.faceRole,
              player.faceFaction,
              size: 38,
            ),
            name: AppStrings.arenaYou(player.name),
            power: power,
            isPlayer: true,
          );
        }
        final rival = rivals.build(season, seat);
        final leader = rival.members.first.hero;
        return _Row(
          rank: index + 1,
          face: HeroFace(leader.id, leader.role, leader.faction, size: 38),
          name: rival.name,
          power: rival.power,
        );
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.rank,
    required this.face,
    required this.name,
    required this.power,
    this.isPlayer = false,
  });

  final int rank;
  final Widget face;
  final String name;
  final int power;
  final bool isPlayer;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(
      color: isPlayer ? const Color(0xFFF0D595) : null,
      border: const Border(bottom: BorderSide(color: AppColors.paperEdge)),
    ),
    child: Row(
      children: [
        SizedBox(
          width: 34,
          child: Text(
            '$rank',
            style: AppTextStyles.display(
              22,
              color: rank <= 3 ? AppColors.red : AppColors.ink,
            ),
          ),
        ),
        face,
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(fontSize: 18),
          ),
        ),
        Text(
          formatThousands(power),
          style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        ),
      ],
    ),
  );
}
