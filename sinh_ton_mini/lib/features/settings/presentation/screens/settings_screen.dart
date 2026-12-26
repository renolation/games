import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/widgets/menu_button.dart';
import '../../../../core/widgets/menu_layout.dart';
import '../../../../core/widgets/screen_title.dart';
import '../../../ads/ads_di.dart';
import '../providers/settings_notifier.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final showPrivacy = ref.watch(
      adStatusProvider.select((status) => status.privacyOptionsRequired),
    );
    final notifier = ref.read(settingsProvider.notifier);
    return Scaffold(
      body: MenuLayout(
        children: [
          const Spacer(),
          const ScreenTitle(AppStrings.settingsTitle),
          const SizedBox(height: 56),
          MenuButton(
            label: AppStrings.music(settings.music),
            onPressed: notifier.toggleMusic,
          ),
          const SizedBox(height: 20),
          MenuButton(
            label: AppStrings.sound(settings.sound),
            onPressed: notifier.toggleSound,
          ),
          const SizedBox(height: 20),
          MenuButton(
            label: AppStrings.vibration(settings.vibration),
            onPressed: notifier.toggleVibration,
          ),
          const SizedBox(height: 20),
          MenuButton(
            label: AppStrings.damageNumbers(settings.damageNumbers),
            onPressed: notifier.toggleDamageNumbers,
          ),
          if (showPrivacy) ...[
            const SizedBox(height: 20),
            MenuButton(
              label: AppStrings.adPrivacy,
              onPressed: ref.read(adServiceProvider).showPrivacyOptions,
            ),
          ],
          const SizedBox(height: 20),
          MenuButton(
            label: AppStrings.licenses,
            onPressed: () => showLicensePage(
              context: context,
              applicationName: AppStrings.appName,
            ),
          ),
          const SizedBox(height: 40),
          const Spacer(flex: 2),
          MenuButton(
            label: AppStrings.back,
            isPrimary: true,
            onPressed: () => Navigator.pop(context),
          ),
          const Spacer(),
        ],
      ),
    );
  }
}
