import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/platform/platform_providers.dart';
import '../../../limits/domain/batch_allowance.dart';
import '../../../limits/limits_di.dart';
import '../../conversion_di.dart';
import '../../domain/entities/batch_report.dart';
import '../../domain/entities/conversion_result.dart';
import '../../domain/entities/conversion_settings.dart';
import '../../domain/entities/last_batch.dart';
import '../../domain/entities/source_photo.dart';
import '../../domain/output_name.dart';
import '../../domain/usecases/convert_batch.dart';

final batchProvider = NotifierProvider<BatchNotifier, BatchState>(
  BatchNotifier.new,
);

final lastBatchProvider = NotifierProvider<LastBatchNotifier, LastBatch?>(
  LastBatchNotifier.new,
);

class LastBatchNotifier extends Notifier<LastBatch?> {
  @override
  LastBatch? build() => ref.watch(lastBatchRepositoryProvider).read();

  Future<void> save(LastBatch batch) {
    state = batch;
    return ref.read(lastBatchRepositoryProvider).write(batch);
  }
}

class BatchState {
  const BatchState({
    this.settings = const ConversionSettings(),
    this.total = 0,
    this.done = 0,
    this.current,
    this.isRunning = false,
    this.isStopping = false,
    this.inBackground = false,
    this.retrying,
    this.report,
  });

  final ConversionSettings settings;
  final int total;
  final int done;

  /// Photo being converted now, or the last one.
  final SourcePhoto? current;
  final bool isRunning;
  final bool isStopping;

  /// Whether the system lets the batch go on when the app is left.
  final bool inBackground;

  /// Photo of a finished batch that is tried again.
  final SourcePhoto? retrying;

  /// Null until the batch is over.
  final BatchReport? report;

  BatchState copyWith({
    int? done,
    SourcePhoto? current,
    bool? isRunning,
    bool? isStopping,
    bool? inBackground,
    SourcePhoto? Function()? retrying,
    BatchReport? report,
  }) => BatchState(
    settings: settings,
    total: total,
    done: done ?? this.done,
    current: current ?? this.current,
    isRunning: isRunning ?? this.isRunning,
    isStopping: isStopping ?? this.isStopping,
    inBackground: inBackground ?? this.inBackground,
    retrying: retrying == null ? this.retrying : retrying(),
    report: report ?? this.report,
  );
}

class BatchNotifier extends Notifier<BatchState> {
  /// Whether photos of this batch cost points. Stays the same for photos that
  /// are tried again, so a second try is never more expensive than the first.
  bool _usesPoints = false;
  bool _stop = false;

  @override
  BatchState build() {
    final stops = ref.watch(backgroundWorkProvider).stopRequests.listen((_) {
      stop();
    });
    ref.onDispose(stops.cancel);
    return const BatchState();
  }

  Future<void> start(
    List<SourcePhoto> photos,
    ConversionSettings settings,
  ) async {
    if (state.isRunning) return;
    _usesPoints = BatchAllowance.of(
      photos: photos.length,
      points: ref.read(pointsProvider),
      unlimited: ref.read(planProvider) != null,
    ).usesPoints;
    state = BatchState(
      settings: settings,
      total: photos.length,
      current: photos.firstOrNull,
      isRunning: true,
    );
    await _run(photos, const []);
  }

  /// Converts what a stopped batch left.
  Future<void> goOn() async {
    final report = state.report;
    if (state.isRunning || report == null || report.notStarted.isEmpty) return;
    state = BatchState(
      settings: state.settings,
      total: report.total,
      done: report.results.length,
      current: report.notStarted.first,
      isRunning: true,
    );
    await _run(report.notStarted, report.results);
  }

  void stop() {
    if (!state.isRunning) return;
    _stop = true;
    state = state.copyWith(isStopping: true);
  }

  Future<void> _run(
    List<SourcePhoto> photos,
    List<ConversionResult> earlier,
  ) async {
    _stop = false;
    final work = ref.read(backgroundWorkProvider);
    final results = [...earlier];
    final settings = state.settings;
    BatchReport report() => BatchReport(
      format: settings.format,
      results: results,
      notStarted: photos.sublist(results.length - earlier.length),
    );
    try {
      final inBackground = await work.start(total: state.total);
      state = state.copyWith(inBackground: inBackground);
      final next = await ConvertBatch(ref.read(photoConverterProvider))(
        photos,
        settings: settings,
        firstNumber: earlier.length + 1,
        shouldStop: () => _stop,
        onStart: (photo) => state = state.copyWith(current: photo),
        onResult: (result) async {
          results.add(result);
          if (result is ConvertedPhoto) await _account(report().converted);
          state = state.copyWith(done: results.length);
          unawaited(work.progress(state.done, state.total));
        },
      );
      state = state.copyWith(
        isRunning: false,
        report: BatchReport(
          format: settings.format,
          results: results,
          notStarted: next.notStarted,
          end: next.end,
        ),
      );
    } on Exception catch (e, stack) {
      // Nothing is left half done: what was converted is kept and shown.
      Zone.current.handleUncaughtError(e, stack);
      final known = report();
      state = state.copyWith(
        isRunning: false,
        report: BatchReport(
          format: known.format,
          results: known.results,
          notStarted: known.notStarted,
          end: BatchEnd.stopped,
        ),
      );
    } finally {
      await work.stop();
    }
  }

  /// Written after every photo, so that closing the app loses nothing.
  Future<void> _account(List<ConvertedPhoto> converted) async {
    if (_usesPoints && ref.read(planProvider) == null) {
      await ref.read(pointsProvider.notifier).spendOnPhoto();
    }
    await ref
        .read(lastBatchProvider.notifier)
        .save(
          LastBatch(
            count: converted.length,
            format: state.settings.format,
            finishedAt: ref.read(clockProvider)(),
            previewUris: [
              for (final r in converted.take(LastBatch.previewLimit)) r.uri,
            ],
          ),
        );
  }

  /// Tries one failed photo of a finished batch again.
  Future<void> retry(FailedPhoto failed) async {
    final report = state.report;
    if (report == null || state.isRunning || state.retrying != null) return;
    state = state.copyWith(retrying: () => failed.photo);
    final converter = ref.read(photoConverterProvider);
    final settings = state.settings;
    try {
      final taken = {
        for (final n in await converter.existingNames(settings.outputFolder))
          nameKey(n),
        for (final r in report.converted) nameKey(r.name),
      };
      final number = report.results.indexOf(failed) + 1;
      final name = settings.keepName ? failed.photo.name : 'Photo $number';
      final result = await converter.convert(
        failed.photo,
        outputName: uniqueName(
          outputName(name, settings.format.extension),
          taken,
        ),
        settings: settings,
      );
      final next = report.replacing(result);
      if (result is ConvertedPhoto) await _account(next.converted);
      state = state.copyWith(report: next, retrying: () => null);
    } finally {
      if (state.retrying != null) state = state.copyWith(retrying: () => null);
    }
  }
}
