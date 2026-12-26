import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/network/network_monitor.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/cover_art.dart';
import '../../../../shared/widgets/cover_tint.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../library/domain/entities/track.dart';
import '../../../library/presentation/widgets/artist_label.dart';
import '../../../lyrics/domain/online_lyrics.dart';
import '../../../lyrics/lyrics_di.dart';
import '../../playback_di.dart';
import '../widgets/lyrics_view.dart';
import '../widgets/player_deck.dart';

class LyricsScreen extends ConsumerWidget {
  const LyricsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(currentTrackProvider);
    if (track == null) {
      return const Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              DetailTopBar(isModal: true),
              Expanded(child: MessageView(body: AppStrings.nothingPlaying)),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: CoverTint(
        cover: track.cover,
        child: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => Column(
              children: [
                _Header(track),
                Expanded(child: _Body(track)),
                PlayerDeck(
                  gap: PlayerDeck.gapFor(context, box),
                  isLyricsOpen: true,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.track);

  final Track track;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(PlayerDeck.side, 8, 6, 8),
      child: Row(
        children: [
          CoverArt(track.cover, dimension: 52),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  track.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium,
                ),
                Text(
                  artistLabel(track.artist),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium,
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: AppStrings.close,
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
          ),
        ],
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body(this.track);

  final Track track;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lyrics = ref.watch(lyricsProvider(track));
    if (lyrics.isLoading) return const LoadingView();
    if (lyrics.hasError) {
      final isOffline = ref.watch(networkProvider) == NetworkKind.none;
      return MessageView(
        body: lyrics.error is LyricsServiceBusy
            ? AppStrings.lyricsBusy
            : isOffline
            ? AppStrings.lyricsOffline
            : AppStrings.lyricsError,
        actionLabel: AppStrings.tryAgain,
        onAction: () => ref.invalidate(lyricsProvider(track)),
      );
    }
    final value = lyrics.value;
    if (value == null) return _NoLyrics(isLocal: track.key.isLocal);
    // Đổi bài thì bắt đầu lại từ đầu, không giữ chỗ cuộn của bài trước.
    return LyricsView(value, key: ValueKey(track.key));
  }
}

class _NoLyrics extends ConsumerWidget {
  const _NoLyrics({required this.isLocal});

  final bool isLocal;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(lyricsSettingsProvider);
    final reason = !isLocal
        ? AppStrings.noLyricsBody
        : settings.embedded && settings.sidecar
        ? AppStrings.noLyricsBodyLocal
        : AppStrings.noLyricsPlacesOff;
    final muted = context.colors.textMuted;
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 16),
        child: Column(
          children: [
            Icon(Icons.lyrics_outlined, size: 40, color: muted),
            const SizedBox(height: 10),
            Text(
              AppStrings.noLyrics,
              textAlign: TextAlign.center,
              style: text.titleLarge?.copyWith(
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              settings.online
                  ? '$reason ${AppStrings.noLyricsBodyOnline}'
                  : reason,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(fontSize: 15),
            ),
            const SizedBox(height: 22),
            OutlinedButton(
              onPressed: () => unawaited(
                Navigator.of(context).pushNamed(AppRoutes.lyricsSources),
              ),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 48),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                shape: const StadiumBorder(),
                side: BorderSide(color: context.colors.control, width: 1.5),
                foregroundColor: context.colors.text,
                textStyle: text.labelLarge,
              ),
              child: const Text(
                AppStrings.whereToLook,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
