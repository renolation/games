import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_event.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_member.dart';
import 'package:tam_quoc/features/battle/domain/entities/battle_report.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/battle/domain/services/battle_engine.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';
import 'package:tam_quoc/features/campaign/domain/services/stage_enemies.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';

import '../support/fake_player.dart';

/// Đo tỉ lệ thắng từng ải với đội đúng tiến độ. Người chơi giả đi theo lịch định
/// sẵn mà không đánh các ải dọc đường, nên tới được chương xa trong vài phút.
/// Kết quả ghi ra tệp cho `tool/campaign/rhythm.js`.
///
/// `flutter test test/pacing/stage_rhythm_test.dart --dart-define=OUT=/đường/dẫn
/// --dart-define=LUCK=1 --dart-define=CHAPTERS=1,2,3`
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const out = String.fromEnvironment('OUT');
  const luck = int.fromEnvironment('LUCK', defaultValue: 1);
  const battles = int.fromEnvironment('BATTLES', defaultValue: 60);
  final chapters = {
    for (final it in const String.fromEnvironment(
      'CHAPTERS',
      defaultValue: '1,2,3,4,5,6,8,12,16,20',
    ).split(','))
      int.parse(it),
  };
  // Cân mọi ải thì chỉ cần tỉ lệ thắng, bỏ phần nâng cấp rồi đánh lại.
  const isSolving = bool.fromEnvironment('SOLVE');
  const hardChapters = {4, 12};
  const nightmareChapters = {2, 5};
  final all = {for (var it = 1; it <= Stage.chapterCount; it++) it};
  final grid = [
    for (
      var x = isSolving ? 0.4 : 0.6;
      x < (isSolving ? 2.21 : 2.01);
      x += 0.05
    )
      x,
  ];

  test('đo tỉ lệ thắng theo ải', skip: out.isEmpty, () async {
    const hours = [8, 12, 18, 22];
    final player = await FakePlayer.create(
      luck: luck,
      start: DateTime(2026, 5, 4, hours.first),
    );
    final game = player.game;
    final rows = <Map<String, Object?>>[];

    List<BattleMember> team({int extraLevels = 0}) => [
      for (final member
          in game
              .read(squadProvider(LineupKind.campaign))
              .sideNamed('')
              .members)
        BattleMember(
          hero: member.hero,
          slot: member.slot,
          level: member.level + extraLevels,
          stars: member.stars,
          breakthrough: member.breakthrough,
          gear: member.gear,
          boost: member.boost,
          scale: member.scale,
          extraPassives: member.extraPassives,
        ),
    ];

    Map<String, Object> probe(
      Stage stage,
      List<BattleMember> allies,
      double scale,
    ) {
      final enemies = StageEnemies.membersOf(
        stage,
        game.read(heroesProvider),
        extraScale: scale,
      );
      var wins = 0;
      var seconds = 0.0;
      final left = <double>[];
      for (var seed = 1; seed <= battles; seed++) {
        final report = BattleEngine.run(
          allies: allies,
          enemies: enemies,
          seed: seed * 7919,
        );
        seconds += secondsOf(report);
        if (report.isWin) {
          wins++;
        } else {
          left.add(report.enemyHealthLeft);
        }
      }
      left.sort();
      return {
        'x': scale,
        'win': wins / battles,
        'left': left.isEmpty ? 0 : left[left.length ~/ 2],
        'sec': seconds / battles,
      };
    }

    void measure(Stage stage, int day) {
      final allies = team();
      final better = team(extraLevels: 3);
      rows.add({
        'k': stage.difficulty.index,
        's': stage.number,
        'day': day,
        'level': allies.first.level,
        'power': StageEnemies.powerOf(allies),
        'grid': [for (final x in grid) probe(stage, allies, x)],
        if (!isSolving)
          'better': [for (final x in grid) probe(stage, better, x)['win']],
      });
    }

    void clearTo(Difficulty difficulty, int target, Set<int> sampled, int day) {
      final campaign = game.read(campaignControllerProvider);
      if (!game.read(campaignProvider).isDifficultyOpen(difficulty)) return;
      campaign.selectDifficulty(difficulty);
      while (game.read(campaignProvider).clearedIn(difficulty) < target) {
        final stage = game.read(nextStageProvider);
        if (stage == null) break;
        if (sampled.contains(stage.chapter)) measure(stage, day);
        campaign
            .missionFor(stage)
            .settle(
              const BattleReport(units: [], events: [], isWin: true, rounds: 1),
            );
        player.grow(keepsTeam: true);
      }
      campaign.selectDifficulty(Difficulty.normal);
    }

    for (var day = 0; day < Schedule.lastDay; day++) {
      for (final (index, hour) in hours.indexed) {
        player.openAt(DateTime(2026, 5, 4 + day, hour));
        final time = day + (index + 1) / hours.length;
        final before = game.read(campaignProvider).normalCleared;
        player
          ..grow(keepsTeam: before >= Stage.perChapter * 2)
          ..visitTown()
          ..grow(keepsTeam: before >= Stage.perChapter * 2);
        final target = Schedule.normal(time);
        if (index == 0 && day > 1 && day.isEven) player.tryOtherTeam();
        clearTo(Difficulty.normal, target, isSolving ? all : chapters, day + 1);
        clearTo(
          Difficulty.hard,
          Schedule.linear(time, 11.5, 5.4),
          isSolving ? all : hardChapters,
          day + 1,
        );
        clearTo(
          Difficulty.nightmare,
          Schedule.linear(time, 66, 5),
          isSolving ? all : nightmareChapters,
          day + 1,
        );
        player.visitTown();
      }
    }
    File(out).writeAsStringSync(jsonEncode(rows));
  }, timeout: const Timeout(Duration(minutes: 20)));
}

/// Lịch mong muốn của người chơi miễn phí vào game đều mỗi ngày.
abstract final class Schedule {
  static const lastDay = 167;

  /// Ngày qua trùm của từng chương Thường.
  static double bossDay(int chapter) => chapter <= 3
      ? chapter.toDouble()
      : chapter <= 10
      ? 3 + (chapter - 3) * 3
      : 24 + (chapter - 10) * 6.4;

  /// Số ải Thường đã qua: đi một mạch tới ải 10, đợi nửa chương, đi tiếp tới
  /// trùm rồi đợi nửa còn lại.
  static int normal(double time) {
    var cleared = 0;
    for (var chapter = 1; chapter <= Stage.chapterCount; chapter++) {
      final from = chapter == 1 ? 0.0 : bossDay(chapter - 1);
      final to = bossDay(chapter);
      if (time < from) break;
      cleared += time >= to
          ? 15
          : time >= (from + to) / 2
          ? 14
          : 9;
      if (time < to) break;
    }
    return cleared;
  }

  static int linear(double time, double open, double daysPerChapter) =>
      time < open
      ? 0
      : ((time - open) / daysPerChapter * Stage.perChapter).floor().clamp(
          0,
          Stage.count,
        );
}

/// Trận dài chừng này giây ở tốc độ x1, theo giờ diễn trong `BattleDirector`.
double secondsOf(BattleReport report) {
  var seconds = 0.5;
  for (final event in report.events) {
    if (event is ActionStarted) seconds += event.isUltimate ? 2.1 : 0.66;
  }
  return seconds;
}

extension on BattleReport {
  double get enemyHealthLeft {
    var left = 0.0;
    var full = 0.0;
    for (final unit in units) {
      if (!unit.isEnemy) continue;
      left += unit.last.health;
      full += unit.initial.maxHealth;
    }
    return left / full;
  }
}
