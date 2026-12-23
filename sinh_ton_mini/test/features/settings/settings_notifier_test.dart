import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/core/audio/game_audio.dart';
import 'package:sinh_ton_mini/core/storage/key_value_store.dart';
import 'package:sinh_ton_mini/features/settings/data/repositories/stored_settings_repository.dart';
import 'package:sinh_ton_mini/features/settings/domain/entities/game_settings.dart';
import 'package:sinh_ton_mini/features/settings/domain/game_feedback.dart';
import 'package:sinh_ton_mini/features/settings/presentation/providers/settings_notifier.dart';

import '../../support/fakes.dart';

void main() {
  test('each toggle changes only its own setting and is saved', () {
    final store = MemoryStore();
    final container = ProviderContainer.test(
      overrides: testOverrides(store: store),
    );
    final notifier = container.read(settingsProvider.notifier);

    notifier.toggleMusic();
    expect(container.read(settingsProvider), const GameSettings(music: false));

    notifier
      ..toggleMusic()
      ..toggleSound()
      ..toggleVibration();
    const expected = GameSettings(sound: false, vibration: true);
    expect(container.read(settingsProvider), expected);
    expect(StoredSettingsRepository(store).current, expected);
  });

  test('sound and vibration follow the settings', () {
    final audio = FakeAudio();
    final settings = StoredSettingsRepository(MemoryStore());
    var vibrations = 0;
    final feedback = GameFeedback(
      audio: audio,
      settings: settings,
      vibrate: () => vibrations++,
    );
    feedback
      ..play(SoundEffect.kill)
      ..vibrate();
    expect(audio.played, [SoundEffect.kill]);
    expect(vibrations, 0);

    settings.save(const GameSettings(sound: false, vibration: true));
    feedback
      ..play(SoundEffect.kill)
      ..vibrate();
    expect(audio.played, hasLength(1));
    expect(vibrations, 1);
  });
}
