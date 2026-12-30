import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/account_strings.dart';
import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../account_controller.dart';
import '../domain/entities/game_server.dart';
import 'account_labels.dart';
import 'widgets/enter_game.dart';
import 'widgets/server_tile.dart';

/// Màn 153: nhân vật của mình ở trên, mọi server ở dưới.
class ServersScreen extends ConsumerStatefulWidget {
  const ServersScreen({super.key});

  @override
  ConsumerState<ServersScreen> createState() => _ServersScreenState();
}

class _ServersScreenState extends ConsumerState<ServersScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(
      Future.microtask(() {
        if (mounted) return ref.read(accountProvider.notifier).refresh();
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final account = ref.watch(accountProvider);
    final target = account.target;
    final mine = [
      for (final it in account.entries)
        if (it.character != null) it,
    ];
    final others = [
      // Mới mở đứng đầu, đang bảo trì xuống cuối.
      for (final isDown in const [false, true])
        for (final it in account.entries.reversed)
          if (it.character == null && it.server.isDown == isDown) it,
    ];
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(AccountStrings.chooseServer),
      bottom: const BackFooter(),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Column(
                children: [
                  if (mine.isNotEmpty) ...[
                    _group(AccountStrings.yourCharacters, mine, target),
                    const SizedBox(height: 12),
                  ],
                  if (others.isNotEmpty)
                    _group(AccountStrings.allServers, others, target),
                ],
              ),
            ),
          ),
          _enterPanel(target, isBusy: account.isBusy),
        ],
      ),
    );
  }

  Widget _group(String title, List<ServerEntry> entries, ServerEntry target) =>
      PaperPanel(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: AppTextStyles.display(21)),
            for (final entry in entries)
              ServerTile(
                entry,
                isSelected: entry.server.id == target.server.id,
                onTap: () =>
                    ref.read(accountProvider.notifier).choose(entry.server.id),
              ),
          ],
        ),
      );

  Widget _enterPanel(ServerEntry target, {required bool isBusy}) {
    final (:server, :character) = target;
    final hint = server.isDown
        ? AccountStrings.downHint
        : character == null
        ? AccountStrings.startHint
        : AccountStrings.lastPlayed(
            timeText(character.playedAt, now: ref.read(clockProvider)()),
          );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: PaperPanel(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    character == null
                        ? AccountStrings.startAt(server.code)
                        : AccountStrings.continueAt(server.code),
                    style: AppTextStyles.body.copyWith(fontSize: 19),
                  ),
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
            GameButton(
              AccountStrings.enterServer,
              width: 140,
              onPressed: isBusy
                  ? null
                  : () => unawaited(enterGame(context, ref)),
            ),
          ],
        ),
      ),
    );
  }
}
