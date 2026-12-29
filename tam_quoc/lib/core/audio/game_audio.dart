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

/// Nhạc nền lặp liên tục.
enum MusicTrack { town, battle }

/// Phát âm thanh. Lỗi âm thanh không bao giờ được làm gián đoạn trò chơi, nên
/// các hàm ở đây không ném lỗi.
abstract interface class GameAudio {
  Future<void> load();
  void play(SoundEffect effect);

  /// Ngắt lần phát gần nhất, dùng khi người chơi bỏ qua một đoạn diễn.
  void stop(SoundEffect effect);

  /// Đổi bài nền; đang phát đúng bài đó thì giữ nguyên.
  void playMusic(MusicTrack track);
  void setMusicEnabled({required bool enabled});
  void setEffectsEnabled({required bool enabled});
}
