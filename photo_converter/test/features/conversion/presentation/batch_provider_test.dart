import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:photo_converter/core/platform/platform_providers.dart';
import 'package:photo_converter/features/conversion/conversion_di.dart';
import 'package:photo_converter/features/conversion/domain/entities/batch_report.dart';
import 'package:photo_converter/features/conversion/domain/entities/conversion_result.dart';
import 'package:photo_converter/features/conversion/domain/entities/conversion_settings.dart';
import 'package:photo_converter/features/conversion/domain/repositories/photo_converter.dart';
import 'package:photo_converter/features/conversion/presentation/providers/batch_provider.dart';
import 'package:photo_converter/features/limits/domain/entities/plan.dart';
import 'package:photo_converter/features/limits/domain/repositories/plan_store.dart';
import 'package:photo_converter/features/limits/limits_di.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../support/fakes.dart';

class _Work implements BackgroundWork {
  final stops = StreamController<void>.broadcast(sync: true);
  int started = 0;
  int ended = 0;

  @override
  Future<bool> start({required int total}) async {
    started++;
    return true;
  }

  @override
  Future<void> progress(int done, int total) async {}

  @override
  Future<void> stop() async => ended++;

  @override
  Stream<void> get stopRequests => stops.stream;
}

class _NoStore implements PlanStore {
  @override
  Stream<PlanKind> get activations => const Stream.empty();

  @override
  Future<PurchaseOutcome> buy(PlanKind kind) async => PurchaseOutcome.failed;

  @override
  Future<Set<PlanKind>?> owned() async => null;

  @override
  Future<List<Plan>> plans() async => const [];
}

void main() {
  late SharedPreferences preferences;
  late _Work work;

  Future<ProviderContainer> phone(
    FakeConverter converter, {
    int points = 10,
    String? plan,
  }) async {
    SharedPreferences.setMockInitialValues({'points': points, 'plan': ?plan});
    preferences = await SharedPreferences.getInstance();
    work = _Work();
    return ProviderContainer.test(
      overrides: [
        preferencesProvider.overrideWithValue(preferences),
        photoConverterProvider.overrideWithValue(converter),
        backgroundWorkProvider.overrideWithValue(work),
        planStoreProvider.overrideWithValue(_NoStore()),
      ],
    );
  }

  const settings = ConversionSettings();

  test(
    'takes a point for each converted photo, none for a failed one',
    () async {
      final container = await phone(
        FakeConverter(failures: {'IMG_3.heic': FailureReason.damaged}),
      );
      await container.read(batchProvider.notifier).start(photos(8), settings);
      expect(container.read(pointsProvider), 3);
      expect(preferences.getInt('points'), 3);
      expect((work.started, work.ended), (1, 1));
    },
  );

  test('small batches and plans cost no points', () async {
    for (final (count, plan) in [(5, null), (30, 'lifetime')]) {
      final container = await phone(FakeConverter(), plan: plan);
      await container
          .read(batchProvider.notifier)
          .start(photos(count), settings);
      expect(container.read(pointsProvider), 10, reason: '$count photos');
    }
  });

  test('what is stored is right after every single photo', () async {
    final converter = FakeConverter();
    final container = await phone(converter);
    final stored = <(int?, int)>[];
    converter.during = (_) => stored.add((
      preferences.getInt('points'),
      container.read(lastBatchProvider)?.count ?? 0,
    ));
    await container.read(batchProvider.notifier).start(photos(6), settings);
    expect(stored, [(10, 0), (9, 1), (8, 2), (7, 3), (6, 4), (5, 5)]);
  });

  test('stop from the notification keeps what is done', () async {
    final converter = FakeConverter();
    final container = await phone(converter);
    converter.during = (photo) {
      if (photo.uri == 'photo:2') work.stops.add(null);
    };
    final batch = container.read(batchProvider.notifier);
    await batch.start(photos(8), settings);
    final report = container.read(batchProvider).report!;
    expect(report.end, BatchEnd.stopped);
    expect(report.converted, hasLength(2));
    expect(container.read(pointsProvider), 8);

    await batch.goOn();
    final whole = container.read(batchProvider).report!;
    expect(whole.converted, hasLength(8));
    expect(whole.notStarted, isEmpty);
    expect(container.read(pointsProvider), 2);
  });

  test('a second try costs a point only when it works', () async {
    final failures = {'IMG_1.heic': FailureReason.notOnPhone};
    final container = await phone(FakeConverter(failures: failures));
    final batch = container.read(batchProvider.notifier);
    await batch.start(photos(6), settings);
    expect(container.read(pointsProvider), 5);
    FailedPhoto failed() => container.read(batchProvider).report!.failed.single;
    await batch.retry(failed());
    expect(container.read(pointsProvider), 5);
    failures.clear();
    await batch.retry(failed());
    expect(container.read(pointsProvider), 4);
    expect(container.read(batchProvider).report!.failed, isEmpty);
  });
}
