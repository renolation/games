import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/messages.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../../shared/widgets/setting_rows.dart';
import '../../domain/headphone_profile.dart';
import '../../sound_di.dart';

class HeadphoneProfilesScreen extends ConsumerWidget {
  const HeadphoneProfilesScreen({super.key});

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    try {
      await ref.read(headphoneProfilesProvider.notifier).import();
    } on FormatException {
      if (context.mounted) showMessage(context, AppStrings.profileUnreadable);
    } on Object {
      if (context.mounted) showMessage(context, AppStrings.noFilePicker);
    }
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    HeadphoneProfile profile,
  ) async {
    final notifier = ref.read(headphoneProfilesProvider.notifier);
    final isSure = await confirm(
      context,
      title: profile.name,
      body: AppStrings.removeProfileBody,
      action: AppStrings.removeProfile,
    );
    if (isSure) notifier.remove(profile);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profiles = ref.watch(headphoneProfilesProvider);
    final selected = ref.watch(headphoneProfileProvider)?.name;
    final notifier = ref.read(soundProvider.notifier);
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            const DetailTopBar(),
            const ScreenHeader(title: AppStrings.headphoneProfile),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                screenPadding,
                0,
                screenPadding,
                12,
              ),
              child: Text(
                AppStrings.headphoneProfileBody,
                style: text.bodyLarge?.copyWith(color: colors.textMuted),
              ),
            ),
            _ProfileTile(
              title: AppStrings.noProfile,
              body: AppStrings.noProfileBody,
              isSelected: selected == null,
              onTap: () => notifier.selectProfile(null),
            ),
            for (final profile in profiles)
              _ProfileTile(
                title: profile.name,
                body: AppStrings.profileSummary(
                  profile.filters.length,
                  profile.preampDb,
                ),
                isSelected: selected == profile.name,
                onTap: () => notifier.selectProfile(profile.name),
                onRemove: () => unawaited(_remove(context, ref, profile)),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                screenPadding,
                20,
                screenPadding,
                12,
              ),
              child: FilledButton.icon(
                onPressed: () => unawaited(_import(context, ref)),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: const StadiumBorder(),
                  backgroundColor: colors.accent,
                  foregroundColor: colors.onAccent,
                  textStyle: text.labelLarge,
                ),
                icon: const Icon(Icons.add_rounded),
                label: const Text(AppStrings.importProfile),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: screenPadding),
              child: Text(AppStrings.importProfileNote, style: text.bodyMedium),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileTile extends StatelessWidget {
  const _ProfileTile({
    required this.title,
    required this.body,
    required this.isSelected,
    required this.onTap,
    this.onRemove,
  });

  final String title;
  final String body;
  final bool isSelected;
  final VoidCallback onTap;

  /// Giữ lâu để xóa.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    return DividedRow(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: isSelected,
        onLongPressHint: onRemove == null ? null : AppStrings.removeProfile,
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          minTileHeight: 68,
          leading: Icon(
            isSelected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_unchecked_rounded,
            color: isSelected ? colors.accent : colors.control,
          ),
          title: Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.titleMedium,
          ),
          subtitle: Text(body, style: text.bodyMedium),
          onTap: onTap,
          onLongPress: onRemove,
        ),
      ),
    );
  }
}
