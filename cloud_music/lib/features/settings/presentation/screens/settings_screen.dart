import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/tab_navigation.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../downloads/domain/download_item.dart';
import '../../../downloads/downloads_di.dart';
import '../../../sources/sources_di.dart';
import '../../domain/app_settings.dart';
import '../../settings_di.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final hasServer = ref.watch(accountsProvider.select((a) => a.isNotEmpty));
    final notifier = ref.read(settingsProvider.notifier);
    final bytes = (ref.watch(downloadsProvider).value ?? const <DownloadItem>[])
        .fold(0, (sum, item) => sum + item.sizeBytes);
    return Scaffold(
      body: SafeArea(
        child: ListView(
          children: [
            const DetailTopBar(),
            const ScreenHeader(title: AppStrings.settings),
            const SectionTitle(AppStrings.appearance),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: screenPadding),
              child: Row(
                spacing: 8,
                children: [
                  for (final (mode, icon, label) in const [
                    (
                      AppThemeMode.light,
                      Icons.light_mode_outlined,
                      AppStrings.light,
                    ),
                    (
                      AppThemeMode.dark,
                      Icons.dark_mode_outlined,
                      AppStrings.dark,
                    ),
                    (
                      AppThemeMode.system,
                      Icons.smartphone_rounded,
                      AppStrings.system,
                    ),
                  ])
                    Expanded(
                      child: _ThemeOption(
                        icon: icon,
                        label: label,
                        isSelected: settings.theme == mode,
                        onTap: () => notifier.setTheme(mode),
                      ),
                    ),
                ],
              ),
            ),
            const SectionTitle(AppStrings.playbackAndDownloads),
            _SwitchRow(
              title: AppStrings.prepareNext,
              body: AppStrings.prepareNextBody,
              value: settings.prepareNext,
              onChanged: (value) => notifier.setPrepareNext(enabled: value),
            ),
            // Hai mục này chỉ có nghĩa khi có server.
            if (hasServer) ...[
              _SwitchRow(
                title: AppStrings.wifiOnly,
                body: settings.wifiOnly
                    ? AppStrings.wifiOnlyBody
                    : AppStrings.anyNetworkBody,
                value: settings.wifiOnly,
                onChanged: (value) => notifier.setWifiOnly(enabled: value),
              ),
              _SwitchRow(
                title: AppStrings.sendPlays,
                body: AppStrings.sendPlaysBody,
                value: settings.sendPlays,
                onChanged: (value) => notifier.setSendPlays(enabled: value),
              ),
            ],
            _LinkRow(
              title: AppStrings.storage,
              body: AppStrings.musicSize(formatBytes(bytes)),
              onTap: () {
                Navigator.of(context).pop();
                ref.read(tabProvider.notifier).select(AppTab.downloads);
              },
            ),
            const SectionTitle(AppStrings.about),
            _LinkRow(
              title: AppStrings.privacy,
              body: AppStrings.privacyBody,
              onTap: () =>
                  unawaited(Navigator.of(context).pushNamed(AppRoutes.privacy)),
            ),
            _LinkRow(
              title: AppStrings.licenses,
              onTap: () => showLicensePage(
                context: context,
                applicationName: AppStrings.appName,
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class _ThemeOption extends StatelessWidget {
  const _ThemeOption({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: isSelected,
    child: Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isSelected ? context.colors.accent : context.colors.outline,
          width: isSelected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            children: [
              Icon(icon),
              const SizedBox(height: 8),
              Text(
                label,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 15,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.body,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String body;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => _Divided(
    child: SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(body, style: Theme.of(context).textTheme.bodyMedium),
      value: value,
      onChanged: onChanged,
    ),
  );
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.title, this.body, required this.onTap});

  final String title;
  final String? body;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => _Divided(
    child: ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: Theme.of(context).textTheme.titleMedium),
      subtitle: body == null
          ? null
          : Text(body!, style: Theme.of(context).textTheme.bodyMedium),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: context.colors.textMuted,
      ),
      onTap: onTap,
    ),
  );
}

class _Divided extends StatelessWidget {
  const _Divided({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: screenPadding),
    child: Column(
      children: [
        child,
        Divider(height: 1, color: context.colors.outline),
      ],
    ),
  );
}
