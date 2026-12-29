import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/lineup.dart';

const lineupsSlice = SaveSlice<Lineups>(
  'lineups',
  decode: _decode,
  encode: _encode,
);

Lineups _decode(Map<String, Object?> json) {
  var lineups = const Lineups();
  for (final kind in LineupKind.values) {
    if (!json.containsKey(kind.name)) continue;
    final saved = json.readObject(kind.name);
    final slots = saved.readObject('slots');
    var lineup = Lineup(
      shape:
          saved.readEnum('shape', FormationShape.values) ??
          FormationShape.thunder,
    );
    for (final slot in lineup.shape.slots) {
      if (slots['$slot'] case final String heroId
          when !lineup.contains(heroId)) {
        lineup = lineup.place(heroId, slot);
      }
    }
    lineups = lineups.withLineup(kind, lineup);
  }
  return lineups;
}

Map<String, Object?> _encode(Lineups lineups) => {
  for (final kind in LineupKind.values)
    if (lineups.isSaved(kind))
      kind.name: {
        'shape': lineups.of(kind).shape.name,
        'slots': {
          for (final MapEntry(key: slot, value: heroId)
              in lineups.of(kind).slots.entries)
            '$slot': heroId,
        },
      },
};
