enum SoundEffect {
  tap,
  reward,
  levelUp,
  victory,
  defeat,
  hit,
  cast,
  quanVuSlash,
  quanVuFilm,
  quanVuUltimate,
}

/// Phát âm thanh. Lỗi âm thanh không bao giờ được làm gián đoạn trò chơi, nên
/// các hàm ở đây không ném lỗi.
abstract interface class GameAudio {
  Future<void> load();
  void play(SoundEffect effect);

  /// Ngắt lần phát gần nhất, dùng khi người chơi bỏ qua một đoạn diễn.
  void stop(SoundEffect effect);
  void setEffectsEnabled({required bool enabled});
}
