import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_colors.dart';
import '../../../../core/app_routes.dart';
import '../../../../core/app_strings.dart';
import '../../../../core/app_text_styles.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_rows.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../limits/domain/batch_allowance.dart';
import '../../../limits/limits_di.dart';
import '../../../picker/picker_di.dart';
import '../../../settings/settings_di.dart';
import '../../conversion_di.dart';
import '../../domain/entities/conversion_settings.dart';
import '../../domain/entities/photo_format.dart';
import '../../domain/entities/source_photo.dart';
import '../providers/batch_provider.dart';
import '../providers/selection_provider.dart';

class SelectedScreen extends ConsumerWidget {
  const SelectedScreen({super.key});

  static const _columns = 4;
  static const _shownPhotos = 12;
  static const _common = [PhotoFormat.jpg, PhotoFormat.png, PhotoFormat.webp];

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final photos = ref.read(selectionProvider);
    final List<SourcePhoto>? next;
    if (libraryEnabled) {
      next = await Navigator.pushNamed<List<SourcePhoto>>(
        context,
        AppRoutes.choosePhotos,
        arguments: photos,
      );
    } else {
      final picked = await ref
          .read(photoPickerProvider)
          .pick(PhotoSource.picker);
      next = picked == null ? null : [...photos, ...picked];
    }
    if (next == null || !context.mounted) return;
    ref.read(selectionProvider.notifier).set(next);
  }

  Future<void> _convert(BuildContext context, WidgetRef ref) async {
    final photos = ref.read(selectionProvider);
    final allowance = BatchAllowance.of(
      photos: photos.length,
      points: ref.read(pointsProvider),
      unlimited: ref.read(planProvider) != null,
    );
    var count = photos.length;
    if (!allowance.isComplete) {
      final allowed = await Navigator.pushNamed<int>(
        context,
        AppRoutes.limit,
        arguments: photos,
      );
      if (allowed == null || !context.mounted) return;
      count = allowed;
    }
    ref
        .read(batchProvider.notifier)
        .start(photos.take(count).toList(), ref.read(settingsProvider))
        .ignore();
    await Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.converting,
      ModalRoute.withName(AppRoutes.home),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = ref.watch(selectionProvider);
    final settings = ref.watch(settingsProvider);
    final format = settings.format;
    final others = [
      for (final f in ref.watch(writableFormatsProvider).value ?? _common)
        if (!_common.contains(f)) f.label,
    ];
    final namesHidden = photos.any((p) => p.nameHidden);
    final mayMove = photos.any(
      (p) => p.format == PhotoFormat.gif || p.format == PhotoFormat.webp,
    );
    final note =
        AppStrings.formatNotes[format.name] ??
        '${format.label}: ${AppStrings.formatDetails[format.name]}';
    return AppPage(
      title: AppStrings.photoCount(photos.length),
      action: TextButton.icon(
        onPressed: () => _add(context, ref),
        style: TextButton.styleFrom(
          foregroundColor: AppColors.text,
          minimumSize: const Size(48, 48),
        ),
        icon: const Icon(Icons.add, size: 22),
        label: const Text(AppStrings.add, style: AppTextStyles.row),
      ),
      bottom: [
        PrimaryButton(
          AppStrings.convert(photos.length),
          onPressed: photos.isEmpty ? null : () => _convert(context, ref),
        ),
      ],
      children: [
        const SizedBox(height: 4),
        ExcludeSemantics(
          child: GridView.count(
            crossAxisCount: _columns,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            primary: false,
            children: [
              for (final p in photos.take(_shownPhotos))
                PhotoThumb(p.uri, label: p.format?.label ?? ''),
            ],
          ),
        ),
        if (photos.length > _shownPhotos)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              AppStrings.andMore(photos.length - _shownPhotos),
              style: AppTextStyles.detail,
            ),
          ),
        const SectionTitle(AppStrings.convertTo),
        Row(
          spacing: 8,
          children: [
            for (final f in _common)
              Expanded(
                child: _FormatButton(
                  format: f,
                  selected: f == format,
                  onTap: () => ref
                      .read(settingsProvider.notifier)
                      .change(settings.copyWith(format: f)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(note, style: AppTextStyles.detail),
        if (namesHidden) ...[
          const SizedBox(height: 6),
          const Text(AppStrings.hiddenNames, style: AppTextStyles.detail),
        ],
        if (mayMove) ...[
          const SizedBox(height: 6),
          const Text(AppStrings.animationNote, style: AppTextStyles.detail),
        ],
        const SizedBox(height: 4),
        InfoRow(
          icon: Icons.image_outlined,
          title: AppStrings.moreFormats,
          detail: others.isEmpty ? null : others.join(', '),
          onTap: () => Navigator.pushNamed(context, AppRoutes.formats),
        ),
        InfoRow(
          icon: Icons.tune,
          title: format.hasQuality
              ? AppStrings.qualityRow(
                  AppStrings.qualityNames[settings.quality.name]!,
                )
              : AppStrings.optionsRow,
          detail: keptLine(settings, namesHidden: namesHidden),
          onTap: () => Navigator.pushNamed(context, AppRoutes.options),
        ),
      ],
    );
  }
}

/// What the settings keep of the originals, in one line.
String keptLine(ConversionSettings s, {required bool namesHidden}) {
  if (s.keepName && namesHidden) {
    if (!s.format.keepsMetadata) return AppStrings.hiddenNamesNoDatesInFormat;
    return s.keepDate
        ? AppStrings.hiddenNamesSameDates
        : AppStrings.hiddenNamesNoDates;
  }
  if (!s.format.keepsMetadata) {
    return s.keepName ? AppStrings.noDatesInFormat : AppStrings.newNamesNoDates;
  }
  return switch ((s.keepName, s.keepDate)) {
    (true, true) => AppStrings.sameNamesAndDates,
    (true, false) => AppStrings.sameNames,
    (false, true) => AppStrings.sameDates,
    (false, false) => AppStrings.newNames,
  };
}

class _FormatButton extends StatelessWidget {
  const _FormatButton({
    required this.format,
    required this.selected,
    required this.onTap,
  });

  final PhotoFormat format;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    inMutuallyExclusiveGroup: true,
    checked: selected,
    child: Material(
      color: selected ? AppColors.text : AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? AppColors.text : AppColors.line,
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Center(
            heightFactor: 1,
            child: FittedBox(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  format.label,
                  style: AppTextStyles.button.copyWith(
                    color: selected ? AppColors.background : null,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
