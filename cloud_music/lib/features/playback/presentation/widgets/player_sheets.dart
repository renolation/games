import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/core_di.dart';
import '../../../../shared/track_actions.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../sound/sound_di.dart';
import '../../domain/entities/playback_state.dart';
import '../../playback_di.dart';

const _sleepMinutes = [15, 30, 45, 60];

void showSleepTimerSheet(BuildContext context, WidgetRef ref) {
  final player = ref.read(playbackControllerProvider);
  final now = ref.read(clockProvider)();
  showActions(context, [
    for (final minutes in _sleepMinutes)
      TrackAction(
        icon: Icons.bedtime_outlined,
        label: AppStrings.minutes(minutes),
        onSelected: () => unawaited(
          player.setSleepTimer(
            SleepTimer.at(now.add(Duration(minutes: minutes))),
          ),
        ),
      ),
    TrackAction(
      icon: Icons.music_note_rounded,
      label: AppStrings.sleepEndOfSong,
      onSelected: () =>
          unawaited(player.setSleepTimer(const SleepTimer.endOfSong())),
    ),
    if (player.state.sleepTimer != null)
      TrackAction(
        icon: Icons.close_rounded,
        label: AppStrings.sleepOff,
        onSelected: () => unawaited(player.setSleepTimer(null)),
      ),
  ]);
}

void showSpeedSheet(BuildContext context) => unawaited(
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    builder: (_) => const _SpeedSheet(),
  ),
);

class _SpeedSheet extends ConsumerWidget {
  const _SpeedSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final speed = ref.watch(playbackProvider.select((s) => s.speed));
    final player = ref.read(playbackControllerProvider);
    final isFixed = ref.watch(soundProvider.select((s) => s.highResolution));
    // Làm tròn một chữ số để 0,1 cộng dồn không lệch.
    void set(double value) =>
        unawaited(player.setSpeed((value.clamp(0.5, 2.0) * 10).round() / 10));
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(screenPadding, 0, screenPadding, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              AppStrings.speed,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (isFixed)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text(
                  AppStrings.highResolutionOn,
                  textAlign: TextAlign.center,
                ),
              ),
            const SizedBox(height: 8),
            Text(
              AppStrings.speedValue(speed),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            Slider(
              min: 0.5,
              max: 2,
              divisions: 15,
              value: speed,
              label: AppStrings.speedValue(speed),
              onChanged: isFixed ? null : set,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final preset in const [0.8, 1.0, 1.2, 1.5])
                  TextButton(
                    onPressed: isFixed ? null : () => set(preset),
                    child: Text(AppStrings.speedValue(preset)),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
