import '../entities/game_settings.dart';

abstract interface class SettingsRepository {
  GameSettings get current;

  void save(GameSettings settings);
}
