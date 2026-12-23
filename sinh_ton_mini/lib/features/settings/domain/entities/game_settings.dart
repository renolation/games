class GameSettings {
  const GameSettings({
    this.music = true,
    this.sound = true,
    this.vibration = false,
  });

  final bool music;
  final bool sound;
  final bool vibration;

  GameSettings copyWith({bool? music, bool? sound, bool? vibration}) {
    return GameSettings(
      music: music ?? this.music,
      sound: sound ?? this.sound,
      vibration: vibration ?? this.vibration,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is GameSettings &&
      other.music == music &&
      other.sound == sound &&
      other.vibration == vibration;

  @override
  int get hashCode => Object.hash(music, sound, vibration);
}
