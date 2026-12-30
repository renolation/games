import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/store_strings.dart';
import '../../../core/settings/game_settings.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_popup.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_row.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../store/domain/entities/store_mode.dart';
import '../../store/store_controller.dart';
import '../../store/store_di.dart';
import '../profile_di.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _showPrivacy(BuildContext context) => unawaited(
    showGamePopup<void>(
      context,
      title: AppStrings.privacy,
      builder: (_) => Text(
        AppStrings.privacyText,
        style: AppTextStyles.body.copyWith(fontSize: 18),
      ),
      actions: (context) => [
        GameButton(
          AppStrings.understood,
          width: 150,
          onPressed: () => Navigator.pop(context),
        ),
      ],
    ),
  );

  Future<void> _startOver(BuildContext context, WidgetRef ref) async {
    final isSure = await showGamePopup<bool>(
      context,
      title: AppStrings.eraseTitle,
      builder: (_) => Text(
        AppStrings.eraseText(ref.read(progressSummaryProvider).heroes),
        textAlign: TextAlign.center,
        style: AppTextStyles.body.copyWith(fontSize: 19),
      ),
      actions: (context) => [
        GameButton(
          AppStrings.keepIt,
          style: GameButtonStyle.teal,
          width: 130,
          onPressed: () => Navigator.pop(context),
        ),
        GameButton(
          AppStrings.erase,
          width: 110,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
    if (isSure != true || !context.mounted) return;
    ref.read(profileControllerProvider).startOver();
    unawaited(
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.opening,
        (_) => false,
      ),
    );
  }

  Future<void> _restore(BuildContext context, WidgetRef ref) async {
    final count = await ref.read(storeControllerProvider).restore();
    if (context.mounted) showGameToast(context, StoreStrings.restored(count));
  }

  Future<void> _eraseTests(BuildContext context, WidgetRef ref) async {
    final isSure = await showGamePopup<bool>(
      context,
      title: StoreStrings.eraseTests,
      builder: (_) => Text(
        StoreStrings.eraseTestsText,
        style: AppTextStyles.body.copyWith(fontSize: 18),
      ),
      actions: (context) => [
        GameButton(
          AppStrings.keepIt,
          style: GameButtonStyle.teal,
          width: 130,
          onPressed: () => Navigator.pop(context),
        ),
        GameButton(
          AppStrings.erase,
          width: 110,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
    if (isSure != true || !context.mounted) return;
    ref.read(storeControllerProvider).eraseTests();
    showGameToast(context, StoreStrings.erased);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final on = ref.watch(settingsProvider);
    Widget toggle(GameSetting setting, String name, String hint) => _Row(
      name: name,
      hint: hint,
      action: _InkSwitch(
        name,
        isOn: on.contains(setting),
        onTap: () => ref.read(settingsProvider.notifier).toggle(setting),
      ),
    );
    Widget row(
      String name,
      String hint,
      String button,
      VoidCallback onTap, {
      GameButtonStyle style = GameButtonStyle.teal,
    }) => _Row(
      name: name,
      hint: hint,
      action: GameButton(
        button,
        isSmall: true,
        width: 82,
        style: style,
        onPressed: onTap,
      ),
    );
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(AppStrings.settings),
      bottom: const BackFooter(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        child: Column(
          children: [
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  toggle(
                    GameSetting.sound,
                    AppStrings.soundSetting,
                    AppStrings.soundHint,
                  ),
                  toggle(
                    GameSetting.music,
                    AppStrings.musicSetting,
                    AppStrings.musicHint,
                  ),
                  toggle(
                    GameSetting.vibration,
                    AppStrings.vibrationSetting,
                    AppStrings.vibrationHint,
                  ),
                  toggle(
                    GameSetting.film,
                    AppStrings.filmSetting,
                    AppStrings.filmHint,
                  ),
                ],
              ),
            ),
            if (ref.watch(isStoreOpenProvider)) ...[
              const SizedBox(height: 12),
              PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    row(
                      StoreStrings.limits,
                      StoreStrings.limitsHint,
                      AppStrings.open,
                      () => unawaited(
                        Navigator.pushNamed(context, AppRoutes.storeLimit),
                      ),
                    ),
                    row(
                      StoreStrings.restore,
                      StoreStrings.restoreHint,
                      StoreStrings.restoreButton,
                      () => unawaited(_restore(context, ref)),
                    ),
                    if (ref.watch(storeModeProvider) == StoreMode.test)
                      row(
                        StoreStrings.eraseTests,
                        StoreStrings.eraseTestsHint,
                        AppStrings.erase,
                        () => unawaited(_eraseTests(context, ref)),
                        style: GameButtonStyle.red,
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  row(
                    AppStrings.backupRow,
                    AppStrings.backupRowHint,
                    AppStrings.open,
                    () => unawaited(
                      Navigator.pushNamed(context, AppRoutes.backup),
                    ),
                  ),
                  row(
                    AppStrings.privacy,
                    AppStrings.privacyHint,
                    AppStrings.see,
                    () => _showPrivacy(context),
                  ),
                  row(
                    AppStrings.licenses,
                    AppStrings.licensesHint,
                    AppStrings.see,
                    () => showLicensePage(
                      context: context,
                      applicationName: AppStrings.appName,
                    ),
                  ),
                  row(
                    AppStrings.startOver,
                    AppStrings.startOverHint,
                    AppStrings.erase,
                    () => unawaited(_startOver(context, ref)),
                    style: GameButtonStyle.red,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppStrings.version,
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.name, required this.hint, required this.action});

  final String name;
  final String hint;
  final Widget action;

  @override
  Widget build(BuildContext context) => PaperRow(
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: AppTextStyles.body.copyWith(fontSize: 19)),
              Text(
                hint,
                style: AppTextStyles.body.copyWith(
                  fontSize: 15,
                  height: 1.2,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        action,
      ],
    ),
  );
}

class _InkSwitch extends StatelessWidget {
  const _InkSwitch(this.name, {required this.isOn, required this.onTap});

  final String name;
  final bool isOn;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    toggled: isOn,
    child: GameTap(
      onTap: onTap,
      label: name,
      child: SizedBox(
        height: 48,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 120),
            width: 72,
            height: 36,
            padding: const EdgeInsets.all(3),
            alignment: isOn ? Alignment.centerRight : Alignment.centerLeft,
            decoration: BoxDecoration(
              color: isOn ? AppColors.good : AppColors.textMuted,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.ink, width: 2),
            ),
            child: Container(
              width: 26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.paper,
                border: Border.all(color: AppColors.ink, width: 2),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
