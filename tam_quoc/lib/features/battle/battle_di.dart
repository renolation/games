import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import 'data/lineup_codec.dart' as codec;
import 'domain/entities/hero_profile.dart';
import 'domain/entities/lineup.dart';

/// Cho feature khác ghi đội hình chung một lần với phần của mình.
const lineupsSlice = codec.lineupsSlice;

/// Mọi tướng trong game, theo mã. `main` nạp rồi override trước khi vẽ màn đầu
/// tiên.
final heroesProvider = Provider<Map<String, HeroProfile>>(
  (ref) => throw StateError('heroesProvider must be overridden'),
);

final lineupsProvider = Provider<Lineups>(
  (ref) =>
      ref.watch(gameSaveProvider.select((save) => save.read(lineupsSlice))),
);

final lineupControllerProvider = Provider<LineupController>(
  LineupController.new,
);

class LineupController {
  LineupController(this._ref);

  final Ref _ref;

  void save(LineupKind kind, Lineup lineup) => _ref
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) => draft.update(
          lineupsSlice,
          (lineups) => lineups.withLineup(kind, lineup),
        ),
      );
}
