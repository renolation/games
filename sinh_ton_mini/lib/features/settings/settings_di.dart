import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/flame_game_audio.dart';
import '../../core/audio/game_audio.dart';
import '../../core/core_di.dart';
import 'data/repositories/stored_settings_repository.dart';
import 'domain/game_feedback.dart';
import 'domain/repositories/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => StoredSettingsRepository(ref.watch(keyValueStoreProvider)),
);

final gameAudioProvider = Provider<GameAudio>((ref) => FlameGameAudio());

final gameFeedbackProvider = Provider<GameFeedback>(
  (ref) => GameFeedback(
    audio: ref.watch(gameAudioProvider),
    settings: ref.watch(settingsRepositoryProvider),
    vibrate: () => unawaited(HapticFeedback.mediumImpact()),
  ),
);
