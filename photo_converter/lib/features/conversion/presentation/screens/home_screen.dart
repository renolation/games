import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_colors.dart';
import '../../../../core/app_routes.dart';
import '../../../../core/app_strings.dart';
import '../../../../core/app_text_styles.dart';
import '../../../../core/formatting.dart';
import '../../../../core/platform/platform_providers.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/headline.dart';
import '../../../../core/widgets/app_rows.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../picker/picker_di.dart';
import '../../domain/entities/source_photo.dart';
import '../providers/batch_provider.dart';
import '../providers/selection_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _opening = false;

  Future<void> _choose(PhotoSource source) async {
    if (_opening) return;
    setState(() => _opening = true);
    try {
      final chosen = source == PhotoSource.library
          ? await Navigator.pushNamed<List<SourcePhoto>>(
              context,
              AppRoutes.choosePhotos,
            )
          : await ref.read(photoPickerProvider).pick(source);
      if (!mounted || chosen == null) return;
      if (chosen.isEmpty) {
        showNote(context, AppStrings.emptyFolder);
        return;
      }
      ref.read(selectionProvider.notifier).set(chosen);
      await Navigator.pushNamed(context, AppRoutes.selected);
    } on PlatformException {
      if (mounted) showNote(context, AppStrings.somethingWrong);
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  @override
  Widget build(BuildContext context) => AppPage(
    title: AppStrings.appName,
    isHome: true,
    action: IconButton(
      tooltip: AppStrings.options,
      color: AppColors.text,
      onPressed: () => Navigator.pushNamed(context, AppRoutes.options),
      icon: const Icon(Icons.tune),
    ),
    children: [
      const SizedBox(height: 28),
      const Headline(AppStrings.headline, style: AppTextStyles.display),
      const SizedBox(height: 14),
      const Text(AppStrings.introduction, style: AppTextStyles.body),
      const SizedBox(height: 24),
      PrimaryButton(
        AppStrings.choosePhotos,
        icon: Icons.image_outlined,
        onPressed: () =>
            _choose(libraryEnabled ? PhotoSource.library : PhotoSource.picker),
      ),
      const SizedBox(height: 10),
      SecondaryButton(
        AppStrings.chooseFolder,
        icon: Icons.folder_outlined,
        onPressed: () => _choose(PhotoSource.folder),
      ),
      const SizedBox(height: 6),
      LinkButton(
        AppStrings.chooseFiles,
        onPressed: () => _choose(PhotoSource.files),
      ),
      const SectionTitle(AppStrings.lastBatch, top: 24),
      const _LastBatchCard(),
    ],
  );
}

class _LastBatchCard extends ConsumerWidget {
  const _LastBatchCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final last = ref.watch(lastBatchProvider);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.subtle,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: last == null
            ? const [
                Text(AppStrings.noBatchYet, style: AppTextStyles.row),
                Text(AppStrings.noBatchYetHint, style: AppTextStyles.detail),
              ]
            : [
                ThumbStrip([
                  for (final uri in last.previewUris) (uri, last.format.label),
                ]),
                const SizedBox(height: 10),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 12,
                  children: [
                    Text(
                      AppStrings.batchTo(last.count, last.format.label),
                      style: AppTextStyles.row,
                    ),
                    Text(
                      formatRecentDay(
                        last.finishedAt,
                        ref.watch(clockProvider)(),
                      ),
                      style: AppTextStyles.body,
                    ),
                  ],
                ),
              ],
      ),
    );
  }
}
