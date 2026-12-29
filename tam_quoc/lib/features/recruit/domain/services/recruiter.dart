import '../../../../core/entities/hero_traits.dart';
import '../../../../core/random/game_random.dart';
import '../../../battle/domain/entities/hero_profile.dart';
import '../entities/recruit_rules.dart';
import '../entities/recruit_state.dart';

typedef DrawResult = ({List<String> heroes, RecruitState state});

/// Luật rút tướng. Mọi con số công bố ở màn Tỉ Lệ đều lấy từ đây.
class Recruiter {
  Recruiter(this.rules, Iterable<HeroProfile> heroes)
    : _pools = {
        for (final rarity in Rarity.values)
          rarity: [
            for (final hero in heroes)
              if (hero.rarity == rarity) hero.id,
          ],
      };

  static const batch = 10;

  final RecruitRules rules;
  final Map<Rarity, List<String>> _pools;

  int countOf(Rarity rarity) => _pools[rarity]!.length;

  int drawsUntilSsr(RecruitState state) => rules.pity - state.sinceSsr;

  /// [focus] là tướng tâm điểm, null khi rút ở đài Cao Cấp. [sure] là các tướng
  /// chắc chắn có mặt trong lượt này.
  DrawResult draw(
    RecruitState state,
    int count,
    GameRandom random, {
    String? focus,
    List<String> sure = const [],
  }) {
    var next = state;
    final heroes = <String>[];
    final rarities = <Rarity>[];
    for (var i = 0; i < count; i++) {
      final promised = i < sure.length ? sure[i] : null;
      final rarity = promised == null
          ? _rollRarity(next, random)
          : _rarityOf(promised);
      final isSsr = rarity == Rarity.ssr;
      heroes.add(promised ?? _pick(rarity, random, focus, next));
      rarities.add(rarity);
      next = next.copyWith(
        total: next.total + 1,
        sinceSsr: isSsr ? 0 : next.sinceSsr + 1,
        isFocusSure: focus != null && isSsr
            ? heroes.last != focus
            : next.isFocusSure,
      );
    }
    if (count >= batch && rarities.every((rarity) => rarity == Rarity.n)) {
      heroes.last = _any(Rarity.r, random);
    }
    if (sure.length > 1) heroes.shuffle(random);
    return (
      heroes: heroes,
      state: count >= batch ? next.copyWith(hasDrawnTen: true) : next,
    );
  }

  Rarity _rollRarity(RecruitState state, GameRandom random) {
    if (state.sinceSsr + 1 >= rules.pity) return Rarity.ssr;
    var roll = random.nextDouble() * 100;
    for (final rarity in Rarity.values) {
      roll -= rules.rates[rarity]!;
      if (roll < 0) return rarity;
    }
    return Rarity.n;
  }

  String _pick(
    Rarity rarity,
    GameRandom random,
    String? focus,
    RecruitState state,
  ) {
    if (rarity != Rarity.ssr || focus == null) return _any(rarity, random);
    final isFocus =
        state.isFocusSure || random.nextDouble() * 100 < rules.focusShare;
    if (isFocus) return focus;
    final others = _pools[Rarity.ssr]!.where((id) => id != focus).toList();
    return others[random.nextInt(others.length)];
  }

  String _any(Rarity rarity, GameRandom random) {
    final pool = _pools[rarity]!;
    return pool[random.nextInt(pool.length)];
  }

  Rarity _rarityOf(String heroId) =>
      _pools.entries.firstWhere((entry) => entry.value.contains(heroId)).key;
}
