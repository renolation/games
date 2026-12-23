enum SoundEffect { shoot, kill, pickup, levelUp, hurt, defeat, victory }

/// Phát âm thanh. Lỗi âm thanh không bao giờ được làm gián đoạn ván chơi, nên
/// các hàm ở đây không ném lỗi.
abstract interface class GameAudio {
  Future<void> load();
  void play(SoundEffect effect);
  void setMusicPlaying({required bool playing});
}
