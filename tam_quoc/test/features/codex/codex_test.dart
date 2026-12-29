import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/hero_traits.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/hero_stats.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/battle/domain/entities/stat_boost.dart';
import 'package:tam_quoc/features/codex/codex_di.dart';
import 'package:tam_quoc/features/codex/domain/services/codex_bonuses.dart';
import 'package:tam_quoc/features/heroes/domain/entities/roster.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';

import '../../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;

  setUp(() async {
    rootBundle.clear();
    game = ProviderContainer(overrides: await testOverrides());
    addTearDown(game.dispose);
  });

  void own(Iterable<String> ids, {int stars = 1}) => game
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) => draft.write(
          rosterSlice,
          Roster({for (final id in ids) id: OwnedHero(stars: stars)}),
        ),
      );
  int jade() => game.read(walletProvider)[GameResource.jade];

  test('dữ liệu: 70 chuyện, 24 duyên, ai cũng có duyên', () {
    final rules = game.read(codexRulesProvider);
    final heroes = game.read(heroesProvider);
    expect(rules.stories.keys.toSet(), heroes.keys.toSet());
    for (final MapEntry(:key, :value) in rules.stories.entries) {
      final sentences = '.'.allMatches(value).length;
      expect(sentences, inInclusiveRange(2, 5), reason: key);
      expect(value.length, lessThan(230), reason: key);
    }
    expect(rules.bonds, hasLength(24));
    expect({for (final it in rules.bonds) it.id}, hasLength(24));
    final linked = <String>{};
    for (final bond in rules.bonds) {
      expect(bond.heroIds.length, inInclusiveRange(2, 4), reason: bond.name);
      expect(bond.heroIds.toSet(), hasLength(bond.heroIds.length));
      final ssr = bond.heroIds.where((id) => heroes[id]!.rarity == Rarity.ssr);
      expect(ssr.length, lessThanOrEqualTo(2), reason: bond.name);
      linked.addAll(bond.heroIds);
    }
    expect(linked, heroes.keys.toSet());
  });

  test('duyên: đủ người thì bật, cả nhóm lên sao thì lên cấp', () {
    own(['chu_du']);
    expect(game.read(bondLevelsProvider)['river'], 0);
    for (final (stars, level) in [(1, 1), (2, 1), (3, 2), (5, 3)]) {
      own(['chu_du', 'ton_sach'], stars: stars);
      expect(game.read(bondLevelsProvider)['river'], level);
      expect(game.read(codexBoostProvider(null)).attack, level);
    }
  });

  test('duyên theo vai chỉ cộng cho vai đó', () {
    own(['dai_kieu', 'tieu_kieu']);
    expect(game.read(codexBoostProvider(HeroRole.support)).health, 1);
    expect(game.read(codexBoostProvider(HeroRole.attacker)).isNone, isTrue);
  });

  test('mốc phe: 5, 8, 12 và đủ cả phe; phe 8 người chỉ có hai mốc', () {
    final rules = game.read(codexRulesProvider);
    int percent(int owned, int total) =>
        CodexBonuses.factionProgress(rules, owned: owned, total: total).percent;
    expect(
      [
        for (final owned in [4, 5, 8, 12, 14, 15]) percent(owned, 15),
      ],
      [0, 1, 2, 3, 3, 4],
    );
    expect(
      [
        for (final owned in [4, 5, 7, 8]) percent(owned, 8),
      ],
      [0, 1, 1, 2],
    );
  });

  test('đủ hết tướng 5 sao thì không chỉ số nào quá 20%', () {
    own(game.read(heroesProvider).keys, stars: 5);
    for (final role in HeroRole.values) {
      final boost = game.read(codexBoostProvider(role));
      for (final stat in BoostStat.values) {
        expect(boost[stat], inInclusiveRange(15, 20), reason: '$role $stat');
      }
    }
  });

  test('lực chiến và chỉ số vào trận đều tính phần Đồ Giám', () {
    own(['chu_du', 'ton_sach']);
    final hero = game.read(rosterHeroProvider('chu_du'))!;
    expect(hero.boost, const StatBoost(attack: 1));
    own(['chu_du']);
    final alone = game.read(rosterHeroProvider('chu_du'))!;
    expect(hero.power, greaterThan(alone.power));
    expect(hero.memberAt(4).boost, hero.boost);
    expect(
      hero.stats.attack,
      const StatBoost(attack: 1).applyTo(alone.stats).attack,
    );
    game
        .read(lineupControllerProvider)
        .save(LineupKind.campaign, const Lineup().fill([alone.profile]));
    expect(game.read(squadProvider(LineupKind.campaign)).power, alone.power);
  });

  test('không cộng gì thì chỉ số giữ nguyên từng đơn vị', () {
    const stats = HeroStats(health: 1751, attack: 233, defense: 67, speed: 9);
    expect(identical(StatBoost.none.applyTo(stats), stats), isTrue);
  });

  test('quà gặp lần đầu: người chơi cũ nhận bù, mỗi tướng một lần', () {
    own(['quan_vu', 'truong_phi', 'tieu_kieu', 'giao_binh']);
    final codex = game.read(codexControllerProvider);
    final before = jade();
    codex.claim({'quan_vu', 'luu_bi'});
    expect(jade(), before + 30);
    codex.claim({'quan_vu'});
    expect(jade(), before + 30);
    codex.claim(game.read(waitingGiftsProvider));
    expect(jade(), before + 30 + 20 + 10 + 10);
    expect(game.read(waitingGiftsProvider), isEmpty);
    own(['quan_vu', 'luu_bi']);
    expect(game.read(waitingGiftsProvider), {'luu_bi'});
  });
}
