import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/core_di.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/format.dart';
import '../../../../shared/messages.dart';
import '../../../../shared/track_actions.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../library/domain/entities/media_key.dart';
import '../../../library/domain/entities/sync_status.dart';
import '../../../library/library_di.dart';
import '../../domain/local_music_state.dart';
import '../../local_music_di.dart';

/// Dòng "This phone" ở đầu màn Nguồn.
class PhoneSourcePanel extends ConsumerWidget {
  const PhoneSourcePanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final state = ref.watch(localMusicProvider);
    final notifier = ref.read(localMusicProvider.notifier);
    final status =
        ref.watch(
          syncStatusProvider.select((all) => all[MediaKey.localAccountId]),
        ) ??
        const SyncStatus();
    final songs =
        ref.watch(songCountsProvider).value?[MediaKey.localAccountId] ?? 0;
    final needsAccess = state.isEnabled && state.needsAccess;
    final isError = needsAccess || (state.isEnabled && status.error != null);
    return Panel(
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      onTap: !state.isEnabled
          ? null
          : needsAccess
          ? () => unawaited(notifier.allow())
          : () => showActions(context, [
              TrackAction(
                icon: Icons.sync_rounded,
                label: AppStrings.scanAgain,
                onSelected: () => unawaited(notifier.scan()),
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
            child: Icon(Icons.smartphone_rounded, color: colors.text),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(AppStrings.thisPhone, style: text.titleMedium),
                Text(
                  _subtitle(state, status, songs, ref.watch(clockProvider)()),
                  style: text.bodyMedium?.copyWith(
                    color: isError && !status.isRunning ? colors.error : null,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            label: AppStrings.showPhoneMusic,
            child: Switch(
              value: state.isEnabled,
              onChanged: (value) =>
                  unawaited(notifier.setEnabled(enabled: value)),
            ),
          ),
        ],
      ),
    );
  }

  static String _subtitle(
    LocalMusicState state,
    SyncStatus status,
    int songs,
    DateTime now,
  ) {
    if (!state.isEnabled) return AppStrings.phoneOff;
    if (state.isBlocked) return AppStrings.phoneNeedsSettings;
    if (state.needsAccess) return AppStrings.phoneNeedsAccess;
    if (status.isRunning) return AppStrings.scanning(status.songs);
    if (status.error case final error?) return errorText(error);
    final lastScanAt = state.lastScanAt;
    return lastScanAt == null
        ? AppStrings.notScanned
        : AppStrings.scanned(songs, formatDaysAgo(lastScanAt, now));
  }
}
