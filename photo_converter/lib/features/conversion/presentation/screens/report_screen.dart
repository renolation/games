import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/app_strings.dart';
import '../../../../core/app_text_styles.dart';
import '../../../../core/formatting.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/headline.dart';
import '../../../../core/widgets/app_rows.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../originals/domain/originals_repository.dart';
import '../../../originals/originals_di.dart';
import '../../conversion_di.dart';
import '../../domain/entities/batch_report.dart';
import '../../domain/entities/conversion_result.dart';
import '../../domain/entities/conversion_settings.dart';
import '../../domain/entities/photo_format.dart';
import '../providers/batch_provider.dart';

/// Result of a batch, complete or not.
class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  /// Originals that can still go to the trash.
  List<String> _trashable = const [];
  int _trashed = 0;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _findTrashable();
  }

  Future<void> _findTrashable() async {
    final report = ref.read(batchProvider).report;
    if (report == null) return;
    final found = await ref.read(originalsRepositoryProvider).trashable([
      for (final r in report.converted) r.photo.uri,
    ]);
    if (mounted) setState(() => _trashable = found);
  }

  /// One system screen at a time.
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    try {
      await action();
    } on PlatformException {
      if (mounted) showNote(context, AppStrings.somethingWrong);
    } finally {
      _busy = false;
    }
  }

  Future<void> _moveToTrash() => _run(() async {
    final uris = _trashable;
    final outcome = await ref
        .read(originalsRepositoryProvider)
        .moveToTrash(uris);
    if (!mounted) return;
    switch (outcome) {
      case TrashOutcome.moved:
        setState(() {
          _trashed += uris.length;
          _trashable = const [];
        });
      case TrashOutcome.declined:
        break;
      case TrashOutcome.failed:
        showNote(context, AppStrings.trashFailed);
    }
  });

  Future<void> _share(BatchReport report) => _run(() async {
    final shared = await ref.read(outputActionsProvider).share([
      for (final r in report.converted) r.uri,
    ], report.format.mimeType);
    if (!shared && mounted) showNote(context, AppStrings.shareFailed);
  });

  Future<void> _openFolder(SaveFolder folder, BatchReport report) =>
      _run(() async {
        final opened = await ref
            .read(outputActionsProvider)
            .openFolder(folder, photoUri: report.converted.first.uri);
        if (!opened && mounted) showNote(context, AppStrings.folderNotOpened);
      });

  void _goOn() {
    ref.read(batchProvider.notifier).goOn().ignore();
    Navigator.pushReplacementNamed(context, AppRoutes.converting);
  }

  Future<void> _retry(FailedPhoto failed) async {
    await ref.read(batchProvider.notifier).retry(failed);
    if (mounted && _trashed == 0) await _findTrashable();
  }

  void _leave() =>
      Navigator.popUntil(context, ModalRoute.withName(AppRoutes.home));

  @override
  Widget build(BuildContext context) {
    final batch = ref.watch(batchProvider);
    final report = batch.report;
    if (report == null) {
      return AppPage(onClose: _leave, children: const []);
    }
    final done = report.converted;
    final failed = report.failed;
    final left = report.notStarted.length;
    final format = report.format.label;
    final isComplete = done.length == report.total;
    final headline = done.isEmpty
        ? AppStrings.noneConverted
        : isComplete
        ? AppStrings.allConverted(done.length, format)
        : AppStrings.someConverted(done.length, report.total, format);
    return AppPage(
      onClose: _leave,
      bottom: [
        if (left > 0)
          PrimaryButton(AppStrings.goOnWith(left), onPressed: _goOn),
        if (done.isNotEmpty)
          left > 0
              ? SecondaryButton(
                  AppStrings.share(done.length, format),
                  icon: Icons.ios_share,
                  onPressed: () => _share(report),
                )
              : PrimaryButton(
                  AppStrings.share(done.length, format),
                  icon: Icons.ios_share,
                  onPressed: () => _share(report),
                ),
        if (left == 0)
          SecondaryButton(AppStrings.convertMore, onPressed: _leave),
      ],
      children: [
        Headline(headline, announceChanges: true),
        const SizedBox(height: 12),
        for (final text in _notes(report, batch.settings))
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(text, style: AppTextStyles.body),
          ),
        if (done.isNotEmpty) ...[
          const SizedBox(height: 12),
          ThumbStrip([for (final r in done.take(6)) (r.uri, format)]),
        ],
        const SizedBox(height: 10),
        if (failed.isNotEmpty) ...[
          const SectionTitle(AppStrings.notConverted, top: 12),
          for (final f in failed)
            InfoRow(
              icon: Icons.warning_amber,
              title: f.photo.name,
              detail: AppStrings.failureReasons[f.reason.name],
              trailing: !f.reason.canRetry
                  ? null
                  : batch.retrying == f.photo
                  ? const SizedBox.square(
                      dimension: 24,
                      child: CircularProgressIndicator(strokeWidth: 2.5),
                    )
                  : LinkButton(
                      AppStrings.tryAgain,
                      onPressed: batch.retrying == null
                          ? () => _retry(f)
                          : null,
                    ),
            ),
        ],
        if (done.isNotEmpty) ...[
          InfoRow(
            icon: Icons.folder_outlined,
            title: batch.settings.outputFolder.label,
            detail: isComplete
                ? AppStrings.openFolder
                : AppStrings.openFolderWith(done.length),
            onTap: () => _openFolder(batch.settings.outputFolder, report),
          ),
          if (report.bytesBefore > 0)
            InfoRow(
              icon: Icons.image_outlined,
              title: AppStrings.sizes(
                formatBytes(report.bytesBefore),
                formatBytes(report.bytesAfter),
              ),
              detail: _compare(report),
            ),
          if (_trashed > 0)
            InfoRow(
              icon: Icons.check,
              title: AppStrings.trashDone(_trashed),
              detail: AppStrings.trashDoneDetail(_trashed),
            ),
          if (_trashable.isNotEmpty)
            InfoRow(
              icon: Icons.delete_outline,
              title: _trashLabel(report.sourceFormat),
              detail: AppStrings.trashConfirm,
              onTap: _moveToTrash,
            ),
        ],
      ],
    );
  }

  String _trashLabel(PhotoFormat? source) => source == null
      ? AppStrings.trashMixed(_trashable.length)
      : AppStrings.trashOriginals(_trashable.length, source.label);

  static String? _compare(BatchReport report) {
    final source = report.sourceFormat;
    if (source == null || source == report.format) return null;
    final (from, to) = (source.label, report.format.label);
    return switch (report.bytesAfter.compareTo(report.bytesBefore)) {
      > 0 => AppStrings.takesMore(to, from),
      < 0 => AppStrings.takesLess(to, from),
      _ => null,
    };
  }

  /// Says only what is true for these photos.
  static List<String> _notes(BatchReport report, ConversionSettings settings) {
    final done = report.converted;
    final left = report.notStarted.length;
    final dated = done.where((r) => r.dateKept).length;
    final moved = done.where((r) => !r.locationKept).length;
    final animated = done.where((r) => r.firstFrameOnly).length;
    final unnamed = settings.keepName
        ? done.where((r) => r.photo.nameHidden).length
        : 0;
    final wantsDates = settings.keepDate && report.format.keepsMetadata;
    return [
      if (report.end == BatchEnd.storageFull)
        AppStrings.storageFull(left)
      else if (left > 0)
        AppStrings.stopped(left),
      if (report.failed.isNotEmpty)
        AppStrings.couldNotRead(report.failed.length),
      if (done.isNotEmpty && report.failed.isEmpty && left == 0)
        ?switch ((
          settings.keepName && unnamed == 0,
          wantsDates && dated == done.length,
        )) {
          (true, true) => AppStrings.namesAndDatesKept,
          (true, false) => AppStrings.namesKept,
          (false, true) => AppStrings.datesKept,
          (false, false) => null,
        },
      if (unnamed > 0) AppStrings.someNamesHidden(unnamed),
      if (done.isNotEmpty && wantsDates && dated < done.length)
        AppStrings.someDatesLost(done.length - dated),
      if (settings.keepLocation && moved > 0)
        AppStrings.someLocationsLost(moved),
      if (animated > 0) AppStrings.firstPictureOnly(animated),
      if (done.isEmpty) AppStrings.originalsUntouched,
    ];
  }
}
