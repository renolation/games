class GameSettings {
  const GameSettings({
    this.music = true,
    this.sound = true,
    this.vibration = false,
    this.damageNumbers = true,
  });

  final bool music;
  final bool sound;
  final bool vibration;
  final bool damageNumbers;

  GameSettings copyWith({
    bool? music,
    bool? sound,
    bool? vibration,
    bool? damageNumbers,
  }) {
    return GameSettings(
      music: music ?? this.music,
      sound: sound ?? this.sound,
      vibration: vibration ?? this.vibration,
      damageNumbers: damageNumbers ?? this.damageNumbers,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GameSettings &&
      other.music == music &&
      other.sound == sound &&
      other.vibration == vibration &&
      other.damageNumbers == damageNumbers;

  @override
  int get hashCode => Object.hash(music, sound, vibration, damageNumbers);
}
