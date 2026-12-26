import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_routes.dart';
import '../../../../core/constants/app_strings.dart';
import '../../../../core/core_di.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/buttons.dart';
import '../../../sound/sound_di.dart';
import '../../domain/entities/play_queue.dart';
import '../../domain/entities/playback_state.dart';
import '../../playback_di.dart';
import 'player_sheets.dart';
import 'seek_bar.dart';

/// Thanh tua, nút điều khiển và hàng nút phụ. Màn Đang phát và màn Lời dùng
/// chung, đặt cùng một chỗ, để chuyển qua lại không thấy nhảy.
class PlayerDeck extends ConsumerWidget {
  const PlayerDeck({super.key, required this.gap, this.isLyricsOpen = false});

  /// Lề hai bên của mọi thứ trên hai màn này.
  static const side = 24.0;

  /// Khoảng cách giữa các khối. Màn thấp thì bớt lại để nhường chỗ cho ảnh bìa;
  /// tính từ khổ màn hình nên hai màn luôn ra cùng một số.
  static double gapFor(BuildContext context, BoxConstraints box) {
    final spare =
        box.maxHeight - heightWithoutCover(context) - (box.maxWidth - side * 2);
    return (spare / 2).clamp(14.0, 32.0);
  }

  /// Chiều cao màn Đang phát trừ ảnh bìa và hai khoảng [gap].
  static double heightWithoutCover(BuildContext context) =>
      _fixedHeight + MediaQuery.textScalerOf(context).scale(_textHeight);

  static const _fixedHeight = 304.0;
  static const _textHeight = 68.0;

  final double gap;
  final bool isLyricsOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playbackProvider);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: side),
          child: SeekBar(quality: state.track?.shortQuality),
        ),
        SizedBox(height: gap),
        // Vùng chạm rộng hơn hình, nên lùi ra cho hình thẳng lề.
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: side - 12),
          child: PlayerControls(),
        ),
        SizedBox(height: gap),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: side - 12),
          child: _ExtrasRow(state, isLyricsOpen: isLyricsOpen),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class PlayerControls extends ConsumerWidget {
  const PlayerControls({super.key, this.playSize = 72});

  final double playSize;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(playbackProvider);
    final colors = context.colors;
    final player = ref.read(playbackControllerProvider);
    final repeat = state.queue.repeat;
    final isShuffled = state.queue.isShuffled;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Semantics(
          toggled: isShuffled,
          child: IconButton(
            onPressed: () => unawaited(player.toggleShuffle()),
            tooltip: AppStrings.shuffle,
            icon: _ModeIcon(Icons.shuffle_rounded, isOn: isShuffled),
          ),
        ),
        IconButton(
          onPressed: () => unawaited(player.skipPrevious()),
          tooltip: AppStrings.previous,
          icon: Icon(Icons.skip_previous_rounded, size: 44, color: colors.text),
        ),
        RoundButton(
          icon: switch (state.phase) {
            PlayPhase.paused => Icons.play_arrow_rounded,
            PlayPhase.waiting => Icons.sync_rounded,
            _ => Icons.pause_rounded,
          },
          label: state.isActive ? AppStrings.pause : AppStrings.play,
          dimension: playSize,
          iconSize: playSize * 0.55,
          isBusy: state.phase == PlayPhase.loading,
          onPressed: () => unawaited(player.toggle()),
        ),
        IconButton(
          onPressed: () => unawaited(player.skipNext()),
          tooltip: AppStrings.next,
          icon: Icon(Icons.skip_next_rounded, size: 44, color: colors.text),
        ),
        IconButton(
          onPressed: () => unawaited(player.cycleRepeat()),
          tooltip: switch (repeat) {
            QueueRepeat.off => AppStrings.repeatOff,
            QueueRepeat.all => AppStrings.repeatAll,
            QueueRepeat.one => AppStrings.repeatOne,
          },
          icon: _ModeIcon(
            repeat == QueueRepeat.one
                ? Icons.repeat_one_rounded
                : Icons.repeat_rounded,
            isOn: repeat != QueueRepeat.off,
          ),
        ),
      ],
    );
  }
}

/// Đang bật thì có thêm chấm tròn, để không chỉ phân biệt bằng màu.
class _ModeIcon extends StatelessWidget {
  const _ModeIcon(this.icon, {required this.isOn});

  final IconData icon;
  final bool isOn;

  @override
  Widget build(BuildContext context) {
    final color = isOn ? context.colors.accent : context.colors.text;
    return Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Icon(icon, color: color),
        if (isOn)
          Positioned(
            bottom: -7,
            child: Container(
              width: 5,
              height: 5,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
      ],
    );
  }
}

class _ExtrasRow extends ConsumerWidget {
  const _ExtrasRow(this.state, {required this.isLyricsOpen});

  final PlaybackState state;
  final bool isLyricsOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final timer = state.sleepTimer;
    final endsAt = timer?.endsAt;
    final sleepLabel = timer == null
        ? AppStrings.sleepTimer
        : endsAt == null
        ? AppStrings.sleepEndOfSong
        : AppStrings.sleepLeft(
            (endsAt.difference(ref.read(clockProvider)()).inSeconds / 60)
                .ceil(),
          );
    Widget button({
      required String label,
      required Widget icon,
      required VoidCallback onPressed,
      bool isOn = false,
    }) => Semantics(
      selected: isOn,
      child: IconButton(
        onPressed: onPressed,
        tooltip: label,
        color: isOn ? colors.accent : colors.textMuted,
        icon: icon,
      ),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        button(
          label: AppStrings.lyrics,
          icon: Icon(
            isLyricsOpen ? Icons.lyrics_rounded : Icons.lyrics_outlined,
          ),
          isOn: isLyricsOpen,
          onPressed: () => isLyricsOpen
              ? Navigator.of(context).pop()
              : unawaited(Navigator.of(context).pushNamed(AppRoutes.lyrics)),
        ),
        button(
          label: sleepLabel,
          icon: Icon(
            timer == null ? Icons.bedtime_outlined : Icons.bedtime_rounded,
          ),
          isOn: timer != null,
          onPressed: () => showSleepTimerSheet(context, ref),
        ),
        button(
          label: AppStrings.speed,
          icon: state.speed == 1
              ? const Icon(Icons.speed_rounded)
              : SizedBox(
                  height: 24,
                  child: FittedBox(
                    child: Text(
                      AppStrings.speedValue(state.speed),
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(color: colors.accent),
                    ),
                  ),
                ),
          isOn: state.speed != 1,
          onPressed: () => showSpeedSheet(context),
        ),
        button(
          label: AppStrings.soundAndEqualizer,
          icon: const Icon(Icons.tune_rounded),
          isOn:
              ref.watch(soundProvider.select((s) => s.isEqualizerOn)) &&
              ref.watch(soundCapabilitiesProvider).equalizer != null,
          onPressed: () =>
              unawaited(Navigator.of(context).pushNamed(AppRoutes.sound)),
        ),
        button(
          label: AppStrings.queue,
          icon: const Icon(Icons.queue_music_rounded),
          onPressed: () =>
              unawaited(Navigator.of(context).pushNamed(AppRoutes.queue)),
        ),
      ],
    );
  }
}
