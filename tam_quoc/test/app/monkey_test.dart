import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/app/app.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/core/storage/key_value_store.dart';
import 'package:tam_quoc/core/widgets/game_tap.dart';
import 'package:tam_quoc/features/inventory/inventory_di.dart';

import '../support/fakes.dart';
import '../support/town.dart';

/// Bấm ngẫu nhiên vào mọi nút đang thấy, thỉnh thoảng tắt mở lại app hoặc
/// nhảy giờ. Không màn nào được báo lỗi, tràn, hay hết nút để bấm.
void main() {
  const taps = int.fromEnvironment('MONKEY_TAPS', defaultValue: 150);
  const seeds = int.fromEnvironment('MONKEY_SEEDS', defaultValue: 2);

  setUpAll(loadGameFonts);

  for (final (name, cleared, size) in const [
    ('người mới', null, Size(402, 874)),
    ('đang ở chương 2', 16, Size(360, 640)),
    ('đã qua chương 6', 60, Size(402, 874)),
    ('đã qua hết', 100, Size(768, 1024)),
  ]) {
    for (var seed = 1; seed <= seeds; seed++) {
      testWidgets('bấm loạn: $name, lần $seed', (tester) async {
        setScreen(tester, size);
        final random = Random(seed);
        final store = MemoryStore();
        final trail = <String>[];
        var now = DateTime(2026, 5, 4, 8);

        Future<void> wait([int frames = 6]) async {
          for (var i = 0; i < frames; i++) {
            await tester.pump(const Duration(milliseconds: 80));
          }
        }

        var launches = 0;
        Future<ProviderContainer> open() async {
          rootBundle.clear();
          final overrides = (await tester.runAsync(
            () => testOverrides(store: store, isNewcomer: cleared == null),
          ))!;
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(
            ProviderScope(
              key: ValueKey(launches++),
              overrides: [
                ...overrides,
                clockProvider.overrideWithValue(() => now),
              ],
              child: const TamQuocApp(),
            ),
          );
          await wait();
          return ProviderScope.containerOf(
            tester.element(find.byType(TamQuocApp)),
          );
        }

        final game = await open();
        if (cleared != null) {
          clearStages(game, cleared);
          game
              .read(gameSaveProvider.notifier)
              .commit(
                (draft) => game
                    .read(rewardGranterProvider)
                    .grant(
                      draft,
                      Reward(
                        resources: ResourceBag({
                          for (final resource in GameResource.values)
                            resource: 100000,
                        }),
                      ),
                    ),
              );
        }
        for (var i = 0; i < taps; i++) {
          final field = find.byType(EditableText).hitTestable();
          if (field.evaluate().isNotEmpty && random.nextInt(3) == 0) {
            await tester.enterText(field.first, 'Khỉ $i');
          }
          final buttons = find
              .byWidgetPredicate((w) => w is GameTap && w.onTap != null)
              .hitTestable()
              .evaluate()
              .toList();
          if (random.nextInt(40) == 0) {
            now = now.add(Duration(hours: random.nextInt(30)));
            trail.add('mở lại lúc $now');
            await open();
          } else if (buttons.isEmpty || random.nextInt(12) == 0) {
            final screen = tester.getSize(find.byType(TamQuocApp));
            final at = Offset(
              random.nextDouble() * screen.width,
              random.nextDouble() * screen.height,
            );
            trail.add('chạm $at');
            await tester.tapAt(at);
          } else {
            final button = buttons[random.nextInt(buttons.length)];
            trail.add('${(button.widget as GameTap).label}');
            await tester.tapAt(
              tester.getCenter(find.byElementPredicate((e) => e == button)),
            );
          }
          await wait();
          final error = tester.takeException();
          if (error != null) {
            fail(
              '$error\nsau: '
              '${trail.skip(max(0, trail.length - 12)).join(' > ')}',
            );
          }
        }
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 30));
      });
    }
  }
}
