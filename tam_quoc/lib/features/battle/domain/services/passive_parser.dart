import '../entities/skill.dart';

/// Đọc một nội tại từ dữ liệu đi kèm app.
abstract final class PassiveParser {
  static Passive parse(Map<String, Object?> json) {
    final start = json.group('onStart');
    final turn = json.group('onTurn');
    final hurt = json.group('onHurt');
    final half = json.group('onHalfHealth');
    final kill = json.group('onKill');
    return Passive(
      name: json['name'] as String? ?? '',
      text: json['text'] as String? ?? '',
      health: json.number('health'),
      attack: json.number('attack'),
      defense: json.number('defense'),
      speed: json.number('speed'),
      critical: json.number('critical'),
      dodge: json.number('dodge'),
      resist: json.number('resist'),
      lifesteal: json.number('lifesteal'),
      pierce: json.number('pierce'),
      startRage: json.number('startRage'),
      teamAttack: json.number('teamAttack'),
      teamHealth: json.number('teamHealth'),
      teamDefense: json.number('teamDefense'),
      teamSpeed: json.number('teamSpeed'),
      teamStartRage: json.number('teamStartRage'),
      factionAttack: json.number('factionAttack'),
      factionHealth: json.number('factionHealth'),
      onStart: start == null
          ? null
          : (
              teamShield: start.number('teamShield'),
              shield: start.number('shield'),
              attackDown: start.number('attackDown'),
              defenseDown: start.number('defenseDown'),
            ),
      onTurn: turn == null
          ? null
          : (heal: turn.number('heal'), teamHeal: turn.number('teamHeal')),
      onHurt: hurt == null
          ? null
          : (rage: hurt.number('rage'), reflect: hurt.number('reflect')),
      onHalfHealth: half == null
          ? null
          : (
              attack: half.number('attack'),
              resist: half.number('resist'),
              shield: half.number('shield'),
              heal: half.number('heal'),
            ),
      onKill: kill == null
          ? null
          : (
              rage: kill.number('rage'),
              attack: kill.number('attack'),
              heal: kill.number('heal'),
            ),
    );
  }
}

extension on Map<String, Object?> {
  double number(String key) => (this[key] as num? ?? 0).toDouble();

  Map<String, Object?>? group(String key) => this[key] as Map<String, Object?>?;
}
