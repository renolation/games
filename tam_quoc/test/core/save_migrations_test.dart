import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/storage/key_value_store.dart';
import 'package:tam_quoc/core/storage/save_document.dart';
import 'package:tam_quoc/core/utils/json_reader.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/quests/quests_di.dart';
import 'package:tam_quoc/features/tower/tower_di.dart';

import '../support/fakes.dart';

/// Tiến trình thật do bản mười ải mỗi chương ghi ra, ở bốn ngày chơi.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final (day, cleared, floor, unlocked) in const [
    (1, {'normal': 21, 'hard': 0, 'nightmare': 0}, 4, <String>{}),
    (6, {'normal': 54, 'hard': 6, 'nightmare': 0}, 29, {'hard'}),
    (25, {'normal': 126, 'hard': 69, 'nightmare': 0}, 122, {'hard'}),
    (
      75,
      {'normal': 150, 'hard': 150, 'nightmare': 75},
      186,
      {'hard', 'nightmare'},
    ),
  ]) {
    test('mở bản lưu ngày $day: giữ đồ, giữ ải, giữ chỗ đã mở', () async {
      final raw = File('test/fixtures/saves/save_$day.json').readAsStringSync();
      final old =
          (jsonDecode(raw) as Map<String, Object?>)['sections']!
              as Map<String, Object?>;
      final store = MemoryStore({SaveDocument.mainKey: raw});
      final game = ProviderContainer.test(
        overrides: await testOverrides(store: store, isNewcomer: true),
      );
      final save = game.read(saveDocumentProvider);

      const moved = {'campaign', 'quests', 'tower', 'tutorial'};
      for (final name in old.keys.where((name) => !moved.contains(name))) {
        expect(save.section(name), old[name], reason: name);
      }
      expect(save.section('campaign').readObject('cleared'), cleared);
      expect(game.read(towerProvider), floor);

      final progress = game.read(campaignProvider);
      // Trần cấp 180 vốn mở sau 10-10 nên ai qua hết bản cũ vẫn còn.
      expect(progress.isHighLevelOpen, cleared['normal']! >= 150);
      expect({for (final kept in progress.keptUnlocks) kept.name}, unlocked);
      expect(
        progress.nextStage(Difficulty.hard) != null,
        unlocked.contains('hard') &&
            progress.clearedIn(Difficulty.hard) < Stage.count &&
            progress.normalCleared > progress.clearedIn(Difficulty.hard),
      );

      // Mốc đã nhận vẫn là đã nhận, và chỉ trỏ tới mốc có thật.
      final claimed = save
          .section('campaign')
          .readList<int>('claimedMilestones');
      final milestones = {
        for (final milestone in game.read(milestonesProvider)) milestone.stage,
      };
      expect(milestones, containsAll(claimed));
      expect(claimed.toSet(), hasLength(claimed.length));
      expect(
        claimed,
        hasLength(
          (old.readObject('campaign'))
              .readList<int>('claimedMilestones')
              .length,
        ),
      );

      // Nhiệm vụ cốt truyện đã nhận cũng vậy.
      final log = game.read(questLogProvider);
      final goals = {
        for (final goal in game.read(questBookProvider).chapters[log.chapter])
          goal.key,
      };
      expect(
        goals,
        containsAll(log.storyClaims.where((key) => !key.startsWith('chest'))),
      );
    });
  }

  test('nâng xong ghi lại thì mở lần sau không nâng thêm lần nữa', () {
    final raw = File('test/fixtures/saves/save_6.json').readAsStringSync();
    final store = MemoryStore({SaveDocument.mainKey: raw});
    final first = SaveDocument(store)..write({'thu': <String, Object?>{}});
    expect(SaveDocument(store).section('campaign'), first.section('campaign'));
  });

  test('nhãn ải giữ nguyên, trùm cũ thành trùm mới, hỏng thì không văng', () {
    int at(int old) => SaveDocument(
      MemoryStore({
        SaveDocument.mainKey: jsonEncode({
          'version': 1,
          'sections': {
            'campaign': {
              'cleared': {'normal': old},
            },
            'quests': {
              'storyClaims': ['stage.x', 'heroes.8'],
            },
          },
        }),
      }),
    ).section('campaign').readObject('cleared').readInt('normal');
    expect([0, 1, 9, 10, 11, 25, 30, 99, 100].map(at), [
      0,
      1,
      9,
      15,
      16,
      35,
      45,
      144,
      150,
    ]);
  });
}
