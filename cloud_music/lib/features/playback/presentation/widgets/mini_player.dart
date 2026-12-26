import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../library/presentation/widgets/artist_label.dart';
import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/cover_art.dart';
import '../../domain/entities/playback_state.dart';
import '../../playback_di.dart';

/// Thanh phát nhỏ phía trên thanh điều hướng. Ẩn khi chưa phát gì.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(currentTrackProvider);
    if (track == null) return const SizedBox.shrink();
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final phase = ref.watch(playbackProvider.select((s) => s.phase));
    final isActive = phase != PlayPhase.paused;
    final isBusy = ref.watch(playbackProvider.select((s) => s.isBusy));
    void open() => unawaited(
      Navigator.of(context, rootNavigator: true).pushNamed(AppRoutes.player),
    );
    final player = ref.read(playbackControllerProvider);
    return GestureDetector(
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) < -200) open();
      },
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
        child: Material(
          color: colors.surface,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: colors.outline),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: open,
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 4, 6),
                  child: Row(
                    children: [
                      CoverArt(track.cover, dimension: 42),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              track.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.titleMedium?.copyWith(fontSize: 15),
                            ),
                            Text(
                              phase == PlayPhase.waiting
                                  ? AppStrings.waitingTitle
                                  : artistLabel(track.artist),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => unawaited(player.toggle()),
                        tooltip: isActive ? AppStrings.pause : AppStrings.play,
                        icon: Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(
                              isActive
                                  ? Icons.pause_rounded
                                  : Icons.play_arrow_rounded,
                              size: isBusy ? 20 : 30,
                            ),
                            // Mạng chậm thì phải thấy là đang mở, không phải đứng.
                            if (isBusy)
                              SizedBox.square(
                                dimension: 32,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: colors.accent,
                                  semanticsLabel: AppStrings.loading,
                                ),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => unawaited(player.skipNext()),
                        tooltip: AppStrings.next,
                        icon: const Icon(Icons.skip_next_rounded, size: 30),
                      ),
                    ],
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: _Progress(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Progress extends ConsumerWidget {
  const _Progress();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playbackPositionProvider);
    final total = state.duration.inMilliseconds;
    return ExcludeSemantics(
      child: Container(
        height: 3,
        color: context.colors.outline,
        alignment: Alignment.centerLeft,
        child: FractionallySizedBox(
          widthFactor: total == 0
              ? 0
              : (state.position.inMilliseconds / total).clamp(0.0, 1.0),
          child: Container(color: context.colors.accent),
        ),
      ),
    );
  }
}
