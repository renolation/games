import 'package:flame/extensions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/boss.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/fruit_bomb.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/components/hazard.dart';
import 'package:sinh_ton_mini/features/gameplay/presentation/game/survival_game.dart';

import '../../../support/fakes.dart';
import 'pump_survival_game.dart';

void main() {
  setUpAll(preloadGameImages);

  Boss summon(SurvivalGame game, int mapIndex) {
    final boss = Boss()
      ..appear(
        game.player.position - Vector2(0, 200),
        hp: 99999,
        mapIndex: mapIndex,
      );
    game
      ..boss = boss
      ..enemies.add(boss);
    game.world.add(boss);
    return boss;
  }

  testWidgets('Vua Sầu Riêng thả trái nổ, nổ ra mùi', (tester) async {
    final (:game, state: _) = await pumpSurvivalGame(tester);
    summon(game, 1);
    await runGame(tester, game, Balance.bossSpecialInterval + 0.1);
    expect(game.bossAttacks.whereType<FruitBomb>(), isNotEmpty);

    await runGame(tester, game, Balance.fruitBombWarn + 0.1);
    expect(game.hazards.any((h) => h.kind == HazardKind.smell), isTrue);
  });
}
