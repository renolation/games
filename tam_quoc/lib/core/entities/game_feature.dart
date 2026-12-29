/// Tính năng mở dần theo số ải Thường đã qua.
enum GameFeature {
  equipment(4),
  idle(5),
  quests(7),
  camp(11),
  tower(13),
  arena(15);

  const GameFeature(this.unlockStage);

  final int unlockStage;
}
