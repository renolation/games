/// Tính năng mở dần theo số ải Thường đã qua.
enum GameFeature {
  equipment(4),
  idle(5),
  quests(7),
  dailyBoss(15),
  camp(16),
  tower(18),
  puzzle(19),
  arena(20),
  dispatch(23),
  pass(30);

  const GameFeature(this.unlockStage);

  final int unlockStage;
}
