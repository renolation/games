import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/messages.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../library/domain/entities/sync_status.dart';
import '../../domain/local_music_device.dart';
import '../../domain/local_music_state.dart';
import '../../local_music_di.dart';

/// Màn Thư viện khi chưa có server và chưa có bài nào để hiện: xin quyền, đang
/// quét, hoặc máy không có nhạc.
class LocalMusicIntro extends ConsumerWidget {
  const LocalMusicIntro._(this.state, this._stage, {this.error});

  final LocalMusicState state;
  final _Stage _stage;
  final String? error;

  /// Null khi có bài để hiện. [songs] null là chưa đọc xong cơ sở dữ liệu.
  static LocalMusicIntro? of(
    LocalMusicState state, {
    required int? songs,
    required SyncStatus? status,
  }) {
    if (!state.isEnabled || state.needsAccess) {
      return LocalMusicIntro._(state, _Stage.access);
    }
    if (songs != null && songs > 0) return null;
    final error = status?.error;
    if (status?.isRunning ?? false) {
      return LocalMusicIntro._(state, _Stage.scanning);
    }
    if (error != null) {
      return LocalMusicIntro._(state, _Stage.empty, error: errorText(error));
    }
    return LocalMusicIntro._(
      state,
      songs == null || state.access == null || state.lastScanAt == null
          ? _Stage.scanning
          : _Stage.empty,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const ScreenHeader(title: AppStrings.library),
          Expanded(
            child: _stage == _Stage.scanning
                ? const LoadingView()
                : _content(context, ref),
          ),
        ],
      ),
    ),
  );

  Widget _content(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final colors = context.colors;
    final notifier = ref.read(localMusicProvider.notifier);
    final isAccess = _stage == _Stage.access;
    void connect() => unawaited(
      Navigator.of(context, rootNavigator: true).pushNamed(AppRoutes.connect),
    );
    final (title, body) = isAccess
        ? (
            AppStrings.localFirstTitle,
            state.access == MusicAccess.granted
                ? AppStrings.localOffBody
                : AppStrings.localFirstBody,
          )
        : (AppStrings.localEmptyTitle, error ?? AppStrings.localEmptyBody);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _EmptyShelf(),
            const SizedBox(height: 26),
            Semantics(
              header: true,
              child: Text(
                title,
                style: text.headlineMedium?.copyWith(fontSize: 25),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: text.bodyLarge?.copyWith(color: colors.textMuted),
            ),
            const SizedBox(height: 24),
            if (isAccess) ...[
              PrimaryButton(
                label: switch (state.access) {
                  MusicAccess.granted => AppStrings.showMySongs,
                  MusicAccess.blocked => AppStrings.openSettings,
                  _ => AppStrings.allowAccess,
                },
                onPressed: () => unawaited(notifier.allow()),
              ),
              const SizedBox(height: 10),
              OutlineButton(
                label: AppStrings.connectServer,
                onPressed: connect,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 20,
                    color: colors.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      AppStrings.localPromise,
                      style: text.bodyMedium,
                    ),
                  ),
                ],
              ),
            ] else ...[
              PrimaryButton(
                label: AppStrings.connectServer,
                onPressed: connect,
              ),
              const SizedBox(height: 10),
              OutlineButton(
                label: AppStrings.scanAgain,
                onPressed: () => unawaited(notifier.scan()),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

enum _Stage { access, scanning, empty }

/// Kệ gáy đĩa chưa có tên, cùng dáng với kệ thật ở màn Thư viện.
class _EmptyShelf extends StatelessWidget {
  const _EmptyShelf();

  static const _spines = [
    (44, 118.0),
    (34, 140.0),
    (50, 104.0),
    (30, 134.0),
    (42, 122.0),
    (38, 144.0),
    (28, 110.0),
    (34, 128.0),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final tinted = Color.lerp(colors.surface, colors.accent, 0.22)!;
    return ExcludeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 6,
            children: [
              for (final (index, (width, height)) in _spines.indexed)
                Expanded(
                  flex: width,
                  child: Container(
                    height: height,
                    decoration: BoxDecoration(
                      color: index % 3 == 0 ? tinted : colors.surfaceMuted,
                      border: Border.all(color: colors.outline, width: 2),
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(3),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          Container(height: 5, color: colors.text),
        ],
      ),
    );
  }
}
