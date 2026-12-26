import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/game_settings.dart';
import '../../settings_di.dart';

final settingsProvider = NotifierProvider<SettingsNotifier, GameSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<GameSettings> {
  @override
  GameSettings build() => ref.watch(settingsRepositoryProvider).current;

  void toggleMusic() => _save(state.copyWith(music: !state.music));

  void toggleSound() => _save(state.copyWith(sound: !state.sound));

  void toggleVibration() => _save(state.copyWith(vibration: !state.vibration));

  void toggleDamageNumbers() =>
      _save(state.copyWith(damageNumbers: !state.damageNumbers));

  void _save(GameSettings next) {
    ref.read(settingsRepositoryProvider).save(next);
    state = next;
  }
}
