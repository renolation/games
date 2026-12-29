import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/features/heroes/domain/services/hero_training.dart';
import 'package:tam_quoc/features/heroes/heroes_controller.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';

import '../../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;
  const id = 'hoang_trung';

  setUp(() async {
    rootBundle.clear();
    game = ProviderContainer(overrides: await testOverrides());
    addTearDown(game.dispose);
  });

  void setWallet(Map<GameResource, int> amounts) => game
      .read(gameSaveProvider.notifier)
      .commit((draft) => draft.write(walletSlice, ResourceBag(amounts)));

  int level() => game.read(rosterProvider)[id]!.level;

  test('lên cấp trừ đúng giá và mạnh hơn', () {
    final cost = game.read(heroEconomyProvider).levelCost(1, 5);
    final power = game.read(rosterHeroProvider(id))!.power;
    setWallet({
      GameResource.gold: cost[GameResource.gold] + 7,
      GameResource.exp: cost[GameResource.exp],
    });
    expect(game.read(heroesControllerProvider).levelUp(id, times: 5), 5);
    expect(level(), 6);
    expect(game.read(walletProvider), ResourceBag({GameResource.gold: 7}));
    expect(game.read(rosterHeroProvider(id))!.power, greaterThan(power));
  });

  test('thiếu một loại thì không trừ gì', () {
    setWallet({GameResource.gold: 1000000});
    expect(game.read(heroesControllerProvider).levelUp(id, times: 5), 0);
    expect(level(), 1);
    expect(game.read(walletProvider)[GameResource.gold], 1000000);
  });

  test('dừng ở trần cấp khi chưa đột phá', () {
    setWallet({GameResource.gold: 99999999, GameResource.exp: 99999999});
    expect(game.read(heroesControllerProvider).levelUp(id, times: 500), 19);
    expect(level(), 20);
    expect(
      game
          .read(heroTrainingProvider)
          .levelBlock(
            game.read(rosterProvider)[id]!,
            game.read(walletProvider),
          ),
      TrainingBlock.levelCap,
    );
  });

  test('trần chung cao hơn sau khi qua hết độ khó Thường', () {
    expect(game.read(maxHeroLevelProvider), 100);
    expect(HeroTraining.maxLevel(isUnlocked: true), 180);
  });
}
