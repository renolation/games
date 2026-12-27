import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/app_strings.dart';
import '../../../../core/app_text_styles.dart';
import '../../../../core/platform/platform_providers.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_rows.dart';
import '../../../conversion/conversion_di.dart';
import '../../../conversion/domain/entities/conversion_settings.dart';
import '../../../limits/limits_di.dart';
import '../../settings_di.dart';

/// https://developer.android.com/google/play/billing/subscriptions
const _subscriptionsPage =
    'https://play.google.com/store/account/subscriptions';

final _needsPrivacyOptionsProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(rewardedAdsProvider).needsPrivacyOptions(),
  retry: (_, _) => null,
);

class OptionsScreen extends ConsumerWidget {
  const OptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    void change(ConversionSettings next) =>
        ref.read(settingsProvider.notifier).change(next);

    Future<void> chooseFolder() async {
      try {
        final folder = await ref.read(outputActionsProvider).chooseFolder();
        if (folder != null) {
          change(ref.read(settingsProvider).copyWith(folder: folder));
        }
      } on PlatformException {
        if (context.mounted) showNote(context, AppStrings.somethingWrong);
      }
    }

    Future<void> openSubscriptions() async {
      final opened = await ref.read(linkOpenerProvider)(_subscriptionsPage);
      if (!opened && context.mounted) {
        showNote(context, AppStrings.somethingWrong);
      }
    }

    return AppPage(
      title: AppStrings.options,
      children: [
        const SectionTitle(AppStrings.photoQuality, top: 12),
        if (settings.format.hasQuality)
          for (final q in PhotoQuality.values)
            ChoiceRow(
              title: AppStrings.qualityNames[q.name]!,
              detail: AppStrings.qualityDetails[q.name]!,
              selected: q == settings.quality,
              onTap: () => change(settings.copyWith(quality: q)),
            )
        else
          Text(
            AppStrings.qualityUnused(settings.format.label),
            style: AppTextStyles.detail,
          ),
        const SectionTitle(AppStrings.keepFromOriginal),
        SwitchRow(
          title: AppStrings.fileName,
          detail: settings.keepName
              ? AppStrings.fileNameExample(settings.format.extension)
              : AppStrings.fileNameOff,
          value: settings.keepName,
          onChanged: (v) => change(settings.copyWith(keepName: v)),
        ),
        SwitchRow(
          title: AppStrings.dateTaken,
          detail: AppStrings.dateTakenDetail,
          value: settings.keepDate,
          onChanged: (v) => change(settings.copyWith(keepDate: v)),
        ),
        SwitchRow(
          title: AppStrings.location,
          detail: AppStrings.locationDetail,
          value: settings.keepLocation,
          onChanged: (v) => change(settings.copyWith(keepLocation: v)),
        ),
        const SectionTitle(AppStrings.saveTo),
        InfoRow(
          icon: Icons.folder_outlined,
          title: settings.outputFolder.label,
          detail: AppStrings.tapToChange,
          onTap: chooseFolder,
        ),
        if (settings.folder != SaveFolder.standard)
          Align(
            alignment: Alignment.centerLeft,
            child: LinkButton(
              AppStrings.useStandardFolder,
              onPressed: () =>
                  change(settings.copyWith(folder: SaveFolder.standard)),
            ),
          ),
        const SectionTitle(AppStrings.plansAndAds),
        InfoRow(
          icon: Icons.all_inclusive,
          title: ref.watch(planProvider) == null
              ? AppStrings.goUnlimited
              : AppStrings.planActive,
          detail: AppStrings.goUnlimitedDetail,
          onTap: () => Navigator.pushNamed(context, AppRoutes.plans),
        ),
        InfoRow(
          icon: Icons.open_in_new,
          title: AppStrings.manageSubscription,
          detail: AppStrings.manageSubscriptionDetail,
          onTap: openSubscriptions,
        ),
        if (ref.watch(_needsPrivacyOptionsProvider).value ?? false)
          InfoRow(
            icon: Icons.privacy_tip_outlined,
            title: AppStrings.adPrivacy,
            onTap: () => ref.read(rewardedAdsProvider).showPrivacyOptions(),
          ),
        InfoRow(
          icon: Icons.description_outlined,
          title: AppStrings.licences,
          onTap: () => showLicensePage(
            context: context,
            applicationName: AppStrings.appName,
          ),
        ),
      ],
    );
  }
}
