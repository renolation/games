import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/account_strings.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_popup.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../../core/widgets/setting_row.dart';
import '../account_controller.dart';
import '../account_di.dart';
import '../domain/entities/account_mode.dart';
import '../domain/entities/character.dart';
import '../domain/entities/save_clash.dart';
import 'account_labels.dart';
import 'widgets/save_clash_popup.dart';

/// Màn 154.
class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  Future<void> _copyCode(BuildContext context, String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (context.mounted) showGameToast(context, AccountStrings.codeCopied);
  }

  Future<void> _sync(BuildContext context, WidgetRef ref) async {
    final result = await ref.read(accountProvider.notifier).sync();
    if (!context.mounted || result == AccountResult.busy) return;
    if (result == AccountResult.clash) {
      await askSaveClash(context, ref);
      return;
    }
    showGameToast(context, problemText(result) ?? AccountStrings.synced);
  }

  void _takeBack(BuildContext context, WidgetRef ref, KeptSave kept) {
    final result = ref.read(accountProvider.notifier).takeBack(kept);
    if (result == AccountResult.busy) return;
    showGameToast(context, problemText(result) ?? AccountStrings.takenBack);
  }

  Future<bool> _confirm(
    BuildContext context, {
    required String title,
    required String text,
    required String yes,
  }) async =>
      await showGamePopup<bool>(
        context,
        title: title,
        builder: (_) => Text(
          text,
          textAlign: TextAlign.center,
          style: AppTextStyles.body.copyWith(fontSize: 19),
        ),
        actions: (context) => [
          GameButton(
            AccountStrings.stay,
            style: GameButtonStyle.teal,
            width: 120,
            onPressed: () => Navigator.pop(context),
          ),
          GameButton(
            yes,
            width: 140,
            onPressed: () => Navigator.pop(context, true),
          ),
        ],
      ) ??
      false;

  Future<void> _signOut(BuildContext context, WidgetRef ref) async {
    final isSure = await _confirm(
      context,
      title: AccountStrings.signOutTitle,
      text: AccountStrings.signOutText,
      yes: AccountStrings.signOut,
    );
    if (!isSure || !context.mounted) return;
    await ref.read(accountProvider.notifier).signOut();
    if (context.mounted) _goToSignIn(context);
  }

  Future<void> _delete(BuildContext context, WidgetRef ref, String name) async {
    final isSure =
        await _confirm(
          context,
          title: AccountStrings.deleteTitle,
          text: AccountStrings.deleteText,
          yes: AccountStrings.deleteNext,
        ) &&
        context.mounted &&
        await _confirm(
          context,
          title: AccountStrings.deleteSureTitle,
          text: AccountStrings.deleteSure(name),
          yes: AccountStrings.deleteNow,
        );
    if (!isSure || !context.mounted) return;
    final result = await ref.read(accountProvider.notifier).deleteAccount();
    if (!context.mounted || result == AccountResult.busy) return;
    showGameToast(context, problemText(result) ?? AccountStrings.deleted);
    if (result == AccountResult.done) _goToSignIn(context);
  }

  void _goToSignIn(BuildContext context) => unawaited(
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.opening,
      (route) => route.isFirst,
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(accountProvider);
    // Tên và cấp trên màn này lấy từ bản đang chơi.
    ref.watch(saveDocumentProvider);
    final account = ref.read(accountProvider.notifier);
    final character = account.playing;
    final code = state.device.active?.user?.publicCode;
    final now = ref.read(clockProvider)();
    final synced = account.lastSync;
    final VoidCallback? syncNow = state.isBusy
        ? null
        : () => unawaited(_sync(context, ref));
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(AccountStrings.account),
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
                  Row(
                    children: [
                      if (character != null) ...[
                        CharacterFace(character, size: 60),
                        const SizedBox(width: 14),
                      ],
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              character?.name ?? '',
                              style: AppTextStyles.display(23),
                            ),
                            Text(state.playing?.label ?? ''),
                            Text(
                              code == null
                                  ? AccountStrings.noCode
                                  : AccountStrings.playerCode(codeText(code)),
                            ),
                          ],
                        ),
                      ),
                      if (code != null)
                        GameButton(
                          AccountStrings.copy,
                          isSmall: true,
                          width: 76,
                          style: GameButtonStyle.teal,
                          onPressed: () => unawaited(_copyCode(context, code)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    AccountStrings.guestHint,
                    style: AppTextStyles.body.copyWith(color: AppColors.red),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  SettingRow(
                    name: AccountStrings.syncRow,
                    hint: synced == null
                        ? AccountStrings.neverSynced
                        : AccountStrings.lastSync(
                            timeText(synced.time, now: now),
                          ),
                    action: GameButton(
                      AccountStrings.sync,
                      isSmall: true,
                      width: 100,
                      onPressed: syncNow,
                    ),
                  ),
                  for (final kept in account.kept)
                    SettingRow(
                      name: AccountStrings.keptRow,
                      hint: _keptText(kept.character, now),
                      action: GameButton(
                        AccountStrings.takeBack,
                        isSmall: true,
                        width: 100,
                        style: GameButtonStyle.teal,
                        onPressed: state.isBusy
                            ? null
                            : () => _takeBack(context, ref, kept),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  GameButton(
                    AccountStrings.switchServer,
                    width: 240,
                    style: GameButtonStyle.teal,
                    onPressed: () => unawaited(
                      Navigator.pushNamed(context, AppRoutes.servers),
                    ),
                  ),
                  const SizedBox(height: 10),
                  GameButton(
                    AccountStrings.signOut,
                    width: 240,
                    style: GameButtonStyle.teal,
                    onPressed: state.isBusy
                        ? null
                        : () => unawaited(_signOut(context, ref)),
                  ),
                  if (ref.watch(accountModeProvider) == AccountMode.test) ...[
                    const SizedBox(height: 10),
                    GameButton(
                      AccountStrings.tests,
                      width: 240,
                      style: GameButtonStyle.gold,
                      onPressed: () => unawaited(
                        Navigator.pushNamed(context, AppRoutes.serverTests),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  GameTap(
                    onTap: state.isBusy
                        ? null
                        : () => unawaited(
                            _delete(context, ref, character?.name ?? ''),
                          ),
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text(
                        AccountStrings.deleteAccount,
                        style: AppTextStyles.body.copyWith(
                          fontSize: 18,
                          color: AppColors.red,
                          decoration: TextDecoration.underline,
                          decorationColor: AppColors.red,
                        ),
                      ),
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

  String _keptText(Character it, DateTime now) =>
      '${AccountStrings.levelAndStage(it.level, stageText(it.stage))} · '
      '${timeText(it.playedAt, now: now)}';
}
