import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/time/game_day.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/hero_profile.dart';
import 'package:tam_quoc/features/camp/camp_di.dart';
import 'package:tam_quoc/features/camp/domain/entities/camp.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/dispatch/data/dispatch_codecs.dart' as codecs;
import 'package:tam_quoc/features/dispatch/dispatch_di.dart';
import 'package:tam_quoc/features/dispatch/domain/entities/dispatch_rules.dart';
import 'package:tam_quoc/features/dispatch/domain/services/dispatch_crew.dart';
import 'package:tam_quoc/features/heroes/domain/entities/roster.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';

import '../../support/fakes.dart';
import '../../support/town.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DateTime now;
  late ProviderContainer game;
  late DispatchController dispatch;

  /// Sáu tướng mà ai cũng có khi vừa mở Tửu Lâu.
  const starters = [
    'truong_phi',
    'hoang_trung',
    'tieu_kieu',
    'trieu_van',
    'quach_gia',
    'giao_binh',
  ];

  void own(Iterable<String> ids) => game
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) => draft.write(
          rosterSlice,
          Roster({for (final id in ids) id: const OwnedHero()}),
        ),
      );
  void pass(Duration time) {
    now = now.add(time);
    game
      ..invalidate(tripsProvider)
      ..invalidate(todayProvider);
  }

  List<String> crewFor(DispatchJob job) => [
    for (final hero in DispatchCrew.pick(job, game.read(freeHeroesProvider))!)
      hero.id,
  ];
  HeroProfile hero(String id) => game.read(heroesProvider)[id]!;

  setUp(() async {
    rootBundle.clear();
    now = DateTime(2026, 5, 4, 8);
    game = ProviderContainer(
      overrides: [
        ...await testOverrides(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(game.dispose);
    clearStages(game, 23);
    own(starters);
    dispatch = game.read(dispatchControllerProvider);
  });

  test('mỗi ngày 6 việc, cùng ngày thì như nhau, tên không trùng', () {
    final rules = game.read(dispatchRulesProvider);
    final ids = [for (final job in rules.allJobs) job.id];
    expect(ids.toSet(), hasLength(ids.length));
    for (var day = 20000; day < 20060; day++) {
      final jobs = rules.on(GameDay(day));
      expect(jobs, hasLength(6));
      expect(
        [for (final job in rules.on(GameDay(day))) job.id],
        [for (final job in jobs) job.id],
      );
      for (final job in jobs) {
        expect(job.time.inHours, inInclusiveRange(2, 8));
      }
    }
  });

  test('sáu tướng đầu luôn đi được 3 việc cùng lúc', () {
    for (var day = 0; day < 60; day++) {
      final jobs = game.read(openJobsProvider).take(3).toList();
      for (final job in jobs) {
        expect(dispatch.send(job, crewFor(job)), isTrue, reason: job.name);
      }
      expect(game.read(tripsProvider), hasLength(3));
      pass(const Duration(days: 1));
      expect(dispatch.claim().isEmpty, isFalse);
    }
  });

  test('Chọn Nhanh tìm được nhóm mỗi khi có nhóm hợp', () {
    final all = game.read(heroesProvider).values.toList();
    for (final job in game.read(dispatchRulesProvider).allJobs) {
      final crew = DispatchCrew.pick(job, all)!;
      expect(DispatchCrew.fits(job, crew), isTrue, reason: job.name);
      expect(crew.toSet(), hasLength(job.heroCount));
      if (job.heroCount > 1) expect(DispatchCrew.isUnited(crew), isTrue);
    }
    final job = game
        .read(dispatchRulesProvider)
        .allJobs
        .firstWhere((it) => it.id == 'letter');
    // Người Thục duy nhất không có vai cần tìm.
    final mixed = [
      hero('giao_binh'),
      hero('tieu_kieu'),
      hero('quach_gia'),
      hero('truong_phi'),
    ];
    expect(DispatchCrew.fits(job, DispatchCrew.pick(job, mixed)!), isTrue);
    expect(DispatchCrew.pick(job, mixed.sublist(0, 3)), isNull);
  });

  test('một tướng một việc, mỗi việc một lần trong ngày', () {
    final [first, second, ...] = game.read(openJobsProvider);
    expect(dispatch.send(first, ['trieu_van']), isTrue);
    expect(dispatch.send(first, ['quach_gia']), isFalse);
    expect(dispatch.send(second, ['trieu_van', 'quach_gia']), isFalse);
    expect(dispatch.send(second, ['quach_gia']), isFalse);
    expect(dispatch.send(second, ['truong_phi', 'quach_gia']), isTrue);
    expect(game.read(openJobsProvider), hasLength(4));
  });

  test('số nhóm theo cấp Đại Sảnh', () {
    final rules = game.read(dispatchRulesProvider);
    expect(
      [for (var hall = 1; hall <= 10; hall++) rules.groupsAt(hall)],
      [
        ...[3, 3, 3],
        ...[4, 4, 4],
        ...[5, 5, 5, 5],
      ],
    );
    expect([rules.nextGroupAt(2), rules.nextGroupAt(5)], [4, 7]);
    expect(rules.nextGroupAt(9), isNull);
    own(game.read(heroesProvider).keys);
    for (final job in game.read(openJobsProvider).take(3)) {
      dispatch.send(job, crewFor(job));
    }
    final next = game.read(openJobsProvider).first;
    expect(dispatch.send(next, crewFor(next)), isFalse);
    game
        .read(gameSaveProvider.notifier)
        .commit(
          (draft) => draft.write(
            campSlice,
            const CampState(levels: {Building.hall: 4}),
          ),
        );
    expect(dispatch.send(next, crewFor(next)), isTrue);
  });

  test('chưa đủ giờ thì chưa nhận được; qua ngày vẫn giữ quà', () {
    final job = game.read(openJobsProvider).first;
    dispatch.send(job, ['trieu_van']);
    final reward = game.read(tripsProvider).single.reward;
    pass(job.time - const Duration(seconds: 1));
    expect(dispatch.claim().isEmpty, isTrue);
    pass(const Duration(days: 9));
    expect(game.read(hasDispatchNewsProvider), isTrue);
    final before = game.read(walletProvider)[GameResource.gold];
    dispatch.claim(game.read(tripsProvider).single);
    expect(
      game.read(walletProvider)[GameResource.gold],
      before + reward.resources[GameResource.gold],
    );
    expect(dispatch.claim().isEmpty, isTrue);
    expect(game.read(freeHeroesProvider), hasLength(6));
  });

  test('cả nhóm cùng phe được thêm quà, lệnh chiêu mộ thì không nhân', () {
    final rules = game.read(dispatchRulesProvider);
    final day = List.generate(
      3,
      GameDay.new,
    ).firstWhere((it) => it.number % rules.orderEveryDays == 0);
    final job = rules.on(day)[rules.orderSlot];
    final alone = dispatch.rewardOf(job).resources;
    final united = dispatch.rewardOf(job, isUnited: true).resources;
    expect(alone[GameResource.recruitOrder], 1);
    expect(united[GameResource.recruitOrder], 1);
    expect(united[GameResource.gold], (alone[GameResource.gold] * 1.2).ceil());
    expect(DispatchCrew.isUnited([hero('trieu_van')]), isFalse);
  });

  test('tổng quà một ngày bằng 15 tới 20% treo máy', () {
    final idle = game.read(idleRulesProvider);
    final progress = game.read(campaignProvider);
    final day = idle.earned(progress, const Duration(days: 1)).resources;
    for (final kind in [
      GameResource.gold,
      GameResource.exp,
      GameResource.breakthroughPill,
    ]) {
      final sum = game
          .read(openJobsProvider)
          .fold(0, (sum, job) => sum + dispatch.rewardOf(job).resources[kind]);
      expect(sum / day[kind], inInclusiveRange(0.14, 0.21), reason: kind.name);
    }
  });

  test('giờ máy lùi thì không phải đợi lâu hơn thời gian của việc', () {
    final job = game.read(openJobsProvider).first;
    dispatch.send(job, ['trieu_van']);
    now = now.subtract(const Duration(days: 3));
    dispatch.settle();
    expect(game.read(tripsProvider).single.left(now), job.time);
    pass(job.time);
    expect(dispatch.claim().isEmpty, isFalse);
  });

  test('lưu rồi đọc lại giữ nguyên nhóm đang đi', () {
    final job = game.read(openJobsProvider)[1];
    dispatch.send(job, crewFor(job));
    final trips = game.read(tripsProvider);
    final again = codecs.dispatchSlice.decode(
      codecs.dispatchSlice.encode(trips),
    );
    expect(
      codecs.dispatchSlice.encode(again),
      codecs.dispatchSlice.encode(trips),
    );
    expect(codecs.dispatchSlice.decode(const {}), isEmpty);
  });
}
