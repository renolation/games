import '../../../../core/entities/resource_bag.dart';
import '../entities/hero_economy.dart';
import '../entities/roster.dart';

/// Vì sao chưa nuôi tiếp được.
enum TrainingBlock { none, levelCap, maxLevel, maxStars, notEnough }

/// Luật lên cấp, đột phá và tăng bậc.
class HeroTraining {
  const HeroTraining(this.economy);

  final HeroEconomy economy;

  /// Trần chung, cao hơn sau khi qua hết độ khó Thường.
  static int maxLevel({required bool isUnlocked}) => isUnlocked ? 180 : 100;

  /// Số cấp lên được trong một lần bấm, không quá [times] và không quá trần.
  int stepsFor(OwnedHero hero, int times) {
    final left = hero.levelCap - hero.level;
    return left < times ? left : times;
  }

  TrainingBlock levelBlock(
    OwnedHero hero,
    ResourceBag wallet, {
    int maxLevel = 100,
  }) {
    if (hero.level >= maxLevel) return TrainingBlock.maxLevel;
    if (hero.isAtCap) return TrainingBlock.levelCap;
    return wallet.covers(economy.levelCost(hero.level))
        ? TrainingBlock.none
        : TrainingBlock.notEnough;
  }

  /// Mức đột phá kế tiếp; null khi đã tới mức cuối được phép.
  BreakthroughCost? nextBreakthrough(OwnedHero hero, {int maxLevel = 100}) {
    if (hero.breakthrough >= economy.breakthroughs.length) return null;
    final next = economy.breakthroughs[hero.breakthrough];
    return next.to > maxLevel ? null : next;
  }

  /// Số bản trùng cho sao kế tiếp; null khi đã đủ sao.
  int? nextStarCopies(OwnedHero hero) => hero.stars >= OwnedHero.maxStars
      ? null
      : economy.starCopies[hero.stars - 1];
}
