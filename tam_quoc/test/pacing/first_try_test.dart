import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/campaign/domain/services/stage_enemies.dart';

import '../support/fake_player.dart';
import '../support/stage_probe.dart';

/// Đo tỉ lệ thắng lần đầu ở ải 10 và trùm với người chơi biết tính, không nạp,
/// đi liền tới khi kẹt. Khác `stage_rhythm_test`: ở đó ngày tới ải là định sẵn.
/// Kết quả cho `tool/campaign/rhythm.js --first-try`.
///
/// `flutter test test/pacing/first_try_test.dart --dart-define=OUT=/đường/dẫn
/// --dart-define=LUCK=1,2,3 --dart-define=DAYS=75`, thêm `STORE=true` để tính cả
/// quà miễn phí của màn Nạp.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT');
  const lucks = String.fromEnvironment('LUCK', defaultValue: '1');
  const days = int.fromEnvironment('DAYS', defaultValue: 75);
  const battles = int.fromEnvironment('BATTLES', defaultValue: 40);
  const hasStore = bool.fromEnvironment('STORE');

  final rows = <Map<String, Object?>>[];

  Future<void> live(int luck) async {
    final start = DateTime(2026, 5, 4, 8);
    final player = await FakePlayer.create(
      luck: luck,
      start: start,
      hasStore: hasStore,
      isWise: true,
    );
    final game = player.game;
    var day = 0;
    player.onFirstTry = (stage, mission) {
      final place = (stage.number - 1) % Stage.perChapter + 1;
      if (stage.chapter < 3 || (place != 10 && place != 15)) return;
      rows.add({
        'k': 0,
        's': stage.number,
        'day': day + 1,
        'grid': [
          for (var x = 0.5; x < 1.21; x += 0.05)
            probeStage(
              allies: mission.ally.members,
              enemies: StageEnemies.membersOf(
                stage,
                game.read(heroesProvider),
                extraScale: x,
              ),
              scale: x,
              battles: battles,
            ),
        ],
      });
    };
    final log = <int>[];
    for (; day < days; day++) {
      for (final hour in const [8, 12, 18, 22]) {
        player.openAt(DateTime(2026, 5, 4 + day, hour));
        if (hasStore) await player.visitStore();
        final isEarly =
            game.read(campaignProvider).normalCleared < Stage.perChapter * 2;
        player
          ..grow(keepsTeam: !isEarly)
          ..visitTown()
          ..grow(keepsTeam: !isEarly)
          ..pushStages()
          ..visitTown();
      }
      log.add(game.read(campaignProvider).normalCleared);
    }
    // ignore: avoid_print
    print('LOG 0 $luck ${jsonEncode(log)}');
  }

  test('đo thắng lần đầu khi tự đi tới', skip: out.isEmpty, () async {
    for (final luck in lucks.split(',')) {
      await live(int.parse(luck));
    }
    File(out).writeAsStringSync(jsonEncode(rows));
  }, timeout: const Timeout(Duration(minutes: 30)));
}
