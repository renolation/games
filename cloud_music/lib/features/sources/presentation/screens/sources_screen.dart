import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/core_di.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/messages.dart';
import '../../../../shared/track_actions.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../library/domain/entities/sync_status.dart';
import '../../../library/library_di.dart';
import '../../../local_music/presentation/widgets/phone_source_panel.dart';
import '../../domain/entities/server_account.dart';
import '../../sources_di.dart';

class SourcesScreen extends ConsumerWidget {
  const SourcesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider);
    void push(String route) =>
        unawaited(Navigator.of(context, rootNavigator: true).pushNamed(route));
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          children: [
            ScreenHeader(
              title: AppStrings.sources,
              actions: [
                IconButton(
                  onPressed: () => push(AppRoutes.settings),
                  tooltip: AppStrings.settings,
                  icon: const Icon(Icons.tune_rounded),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: screenPadding),
              child: Column(
                children: [
                  const PhoneSourcePanel(),
                  const SizedBox(height: 8),
                  for (final account in accounts) ...[
                    _AccountPanel(account),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 6),
                  SoftButton(
                    icon: Icons.add_rounded,
                    label: accounts.isEmpty
                        ? AppStrings.connectServer
                        : AppStrings.addSource,
                    expand: true,
                    onPressed: () => push(AppRoutes.connect),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AccountPanel extends ConsumerWidget {
  const _AccountPanel(this.account);

  final ServerAccount account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final status =
        ref.watch(syncStatusProvider.select((all) => all[account.id])) ??
        const SyncStatus();
    final songs = ref.watch(songCountsProvider).value?[account.id] ?? 0;
    final lastSync = account.lastSyncAt;
    final error = status.error;
    final subtitle = status.isRunning
        ? AppStrings.syncing(status.songs)
        : error != null
        ? errorText(error)
        : lastSync == null
        ? AppStrings.neverUpdated
        : '${AppStrings.songCount(songs)}, '
              '${AppStrings.updated(formatDaysAgo(lastSync, ref.watch(clockProvider)()))}';
    return Panel(
      padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
      onTap: () => showActions(context, [
        TrackAction(
          icon: Icons.sync_rounded,
          label: AppStrings.syncNow,
          onSelected: () => _sync(ref),
        ),
        TrackAction(
          icon: Icons.delete_outline_rounded,
          label: AppStrings.removeServer,
          onSelected: () => unawaited(_remove(context, ref)),
        ),
      ]),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.surfaceMuted,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              account.isSecure ? Icons.dns_outlined : Icons.lock_open_rounded,
              color: colors.text,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  account.userName.isEmpty
                      ? account.name
                      : '${account.name}, ${account.userName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium,
                ),
                Text(
                  subtitle,
                  style: text.bodyMedium?.copyWith(
                    color: error != null && !status.isRunning
                        ? colors.error
                        : null,
                  ),
                ),
              ],
            ),
          ),
          if (status.isRunning)
            Padding(
              padding: const EdgeInsets.all(14),
              child: SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: colors.accent,
                ),
              ),
            )
          else
            IconButton(
              onPressed: () => _sync(ref),
              tooltip: AppStrings.syncNow,
              icon: const Icon(Icons.sync_rounded),
            ),
        ],
      ),
    );
  }

  void _sync(WidgetRef ref) =>
      unawaited(ref.read(librarySyncProvider).sync(account.id));

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    final isSure = await confirm(
      context,
      title: AppStrings.removeServer,
      body: AppStrings.removeServerBody(account.name),
      action: AppStrings.remove,
    );
    if (!isSure) return;
    await ref.read(accountsProvider.notifier).remove(account.id);
  }
}
