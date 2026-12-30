import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/account_strings.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../../core/widgets/setting_row.dart';
import '../account_controller.dart';
import '../account_di.dart';
import '../domain/entities/device_accounts.dart';
import 'account_labels.dart';

/// Tạo người chơi giả và làm server giả hỏng theo ý. Chỉ có khi bật
/// `TEST_SERVER`.
class ServerTestsScreen extends ConsumerStatefulWidget {
  const ServerTestsScreen({super.key});

  @override
  ConsumerState<ServerTestsScreen> createState() => _ServerTestsScreenState();
}

class _ServerTestsScreenState extends ConsumerState<ServerTestsScreen> {
  void _switchTo(LocalAccount? account) {
    ref.read(accountProvider.notifier).switchTo(account);
    unawaited(
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRoutes.opening,
        (route) => route.isFirst,
      ),
    );
  }

  Future<void> _playElsewhere() async {
    final account = ref.read(accountProvider.notifier);
    if (account.lastSync == null) {
      return showGameToast(context, AccountStrings.testNeedsSync);
    }
    final result = await account.playElsewhere();
    if (!mounted) return;
    showGameToast(context, problemText(result) ?? AccountStrings.testDone);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(accountProvider);
    final server = ref.read(fakeAccountApiProvider);
    final account = ref.read(accountProvider.notifier);
    Widget toggle(
      String name, {
      required bool isOn,
      required VoidCallback onTap,
    }) => SettingRow(
      name: name,
      hint: isOn ? AccountStrings.testOn : AccountStrings.testOff,
      action: _button(AccountStrings.testDo, () => setState(onTap)),
    );
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(AccountStrings.testsTitle),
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
                  const Text(AccountStrings.testsText),
                  for (final it in state.device.accounts)
                    SettingRow(
                      name: account.nameOf(it) ?? AccountStrings.unnamedUser,
                      hint: it.user == null
                          ? AccountStrings.noCode
                          : AccountStrings.playerCode(
                              codeText(it.user!.publicCode),
                            ),
                      action: it.key == state.device.activeKey
                          ? const Text(AccountStrings.usingUser)
                          : _button(
                              AccountStrings.useUser,
                              state.isBusy ? null : () => _switchTo(it),
                            ),
                    ),
                  const SizedBox(height: 12),
                  GameButton(
                    AccountStrings.newUser,
                    width: 180,
                    onPressed: state.isBusy ? null : () => _switchTo(null),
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
                  toggle(
                    AccountStrings.testOffline,
                    isOn: server.isOffline,
                    onTap: () => server.isOffline = !server.isOffline,
                  ),
                  for (final (server: it, character: _) in state.entries)
                    toggle(
                      AccountStrings.testDown(it.code),
                      isOn: server.isDown(it.id),
                      onTap: () =>
                          server.setDown(it.id, isDown: !server.isDown(it.id)),
                    ),
                  SettingRow(
                    name: AccountStrings.testExpire,
                    hint: AccountStrings.testExpireHint,
                    action: _button(AccountStrings.testDo, () {
                      server.expireSession();
                      showGameToast(context, AccountStrings.testDone);
                    }),
                  ),
                  if (state.playingId != null)
                    SettingRow(
                      name: AccountStrings.testElsewhere,
                      hint: AccountStrings.testElsewhereHint,
                      action: _button(
                        AccountStrings.testDo,
                        state.isBusy ? null : () => unawaited(_playElsewhere()),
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

  Widget _button(String label, VoidCallback? onPressed) => GameButton(
    label,
    isSmall: true,
    width: 92,
    style: GameButtonStyle.teal,
    onPressed: onPressed,
  );
}
