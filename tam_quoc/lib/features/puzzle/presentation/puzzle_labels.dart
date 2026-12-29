import '../../../core/constants/app_strings.dart';
import '../../battle/domain/entities/hero_profile.dart';
import '../../battle/domain/services/battle_engine.dart';
import '../domain/entities/puzzle_hint.dart';

/// Một câu gợi ý từ điều đúng với mọi cách thắng.
String puzzleHintText(PuzzleHint hint, Map<String, HeroProfile> heroes) {
  final hero = heroes[hint.heroId]!;
  final other = heroes[hint.otherId];
  final name = hero.name;
  return switch (hint.kind) {
    PuzzleHintKind.front => AppStrings.hintFront(name),
    PuzzleHintKind.notFront => AppStrings.hintNotFront(name),
    PuzzleHintKind.back => AppStrings.hintBack(name),
    PuzzleHintKind.notBack => AppStrings.hintNotBack(name),
    PuzzleHintKind.facing =>
      BattleEngine.counters[hero.faction] == other!.faction
          ? AppStrings.hintCounter(name, other.name)
          : AppStrings.hintFacing(name, other.name),
    PuzzleHintKind.notFacing =>
      BattleEngine.counters[other!.faction] == hero.faction
          ? AppStrings.hintCountered(name, other.name)
          : AppStrings.hintNotFacing(name, other.name),
    PuzzleHintKind.topLane => AppStrings.hintLane(name, 0),
    PuzzleHintKind.middleLane => AppStrings.hintLane(name, 1),
    PuzzleHintKind.bottomLane => AppStrings.hintLane(name, 2),
    PuzzleHintKind.opener => AppStrings.hintOpener(name),
    PuzzleHintKind.openerAmong => AppStrings.hintOpenerAmong(name, other!.name),
  };
}
