import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/constants/app_strings.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/pass/domain/entities/pass_node.dart';
import 'package:tam_quoc/features/pass/domain/entities/pass_run.dart';
import 'package:tam_quoc/features/pass/pass_di.dart';
import 'package:tam_quoc/features/pass/presentation/widgets/pass_map_view.dart';

import 'newcomer.dart';

/// Đi hết một chuyến Vượt Quan bằng cách bấm nút trên màn, bắt đầu từ bản đồ.
/// Trả về các loại chặng đã ghé.
Future<Set<NodeKind>> walkPass(Newcomer player) async {
  final Newcomer(:tester, :game) = player;
  final visited = <NodeKind>{};
  PassRun run() => game.read(passRunProvider)!;
  bool shows(String text) =>
      find.text(text).hitTestable().evaluate().isNotEmpty;

  Future<void> tap(String text) async {
    await tester.tap(find.text(text).hitTestable().last);
    await player.wait();
  }

  /// Đợi trận nạp xong hình rồi mới có nút.
  Future<void> waitFor(bool Function() isReady) async {
    for (var i = 0; i < 200 && !isReady(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await player.wait(2);
    }
    expect(isReady(), isTrue, reason: player.visibleTexts.toString());
  }

  Future<void> takeBuff() async {
    if (run().offer.isEmpty) return;
    if (!shows(AppStrings.passTakeBuff)) await tap(AppStrings.passChooseBuff);
    await tap(AppStrings.passTakeBuff);
  }

  Future<void> reviveSomeone() async {
    final fallen = run().fallen.first;
    await tap(
      game
          .read(passTroopsProvider)
          .firstWhere((it) => it.id == fallen)
          .profile
          .name,
    );
  }

  for (var i = 0; i < 80 && !run().isOver; i++) {
    expect(tester.takeException(), isNull);
    await takeBuff();
    final team = game.read(lineupsProvider).of(LineupKind.pass).slots.values;
    if (run().fallen.any(team.contains)) {
      await tap(AppStrings.passChangeTeam);
      await tap(AppStrings.quickFill);
      await tap(AppStrings.save);
    }
    final layer = game.read(passMapProvider)[run().path.length];
    final choices = game.read(passChoicesProvider).toList();
    // Ghé loại chặng chưa gặp trước.
    choices.sort(
      (a, b) =>
          (visited.contains(layer[a].kind) ? 1 : 0) -
          (visited.contains(layer[b].kind) ? 1 : 0),
    );
    final index = choices.first;
    final kind = layer[index].kind;
    visited.add(kind);
    tester.widget<PassMapView>(find.byType(PassMapView)).onSelected(index);
    await player.wait(4);
    switch (kind) {
      case NodeKind.battle || NodeKind.elite || NodeKind.boss:
        await tap(AppStrings.passFight);
        await waitFor(() => shows(AppStrings.battleSkip));
        await player.wait(60);
        await tap(AppStrings.battleSkip);
        await waitFor(
          () =>
              shows(AppStrings.passTakeBuff) ||
              shows(AppStrings.backToMap) ||
              shows(AppStrings.passShopShort),
        );
        if (shows(AppStrings.backToMap)) await tap(AppStrings.backToMap);
      case NodeKind.rest when run().fallen.isNotEmpty:
        await tap(AppStrings.passRevive);
        await reviveSomeone();
      case NodeKind.rest:
        await tap(AppStrings.passHeal(game.read(passRulesProvider).restHeal));
      case NodeKind.event:
        await tap(AppStrings.passLook);
        await player.wait(20);
        await tap(game.read(passEventProvider(index)).options.last.name);
      case NodeKind.merchant:
        await tap(AppStrings.passLook);
        await player.wait(20);
        await tap(AppStrings.passLeaveMerchant);
    }
  }
  expect(tester.takeException(), isNull);
  expect(run().isOver, isTrue);
  expect(find.text(AppStrings.passShopShort), findsOneWidget);
  return visited;
}
