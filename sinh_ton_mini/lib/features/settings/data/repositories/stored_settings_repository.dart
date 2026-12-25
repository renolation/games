import '../../../../core/storage/key_value_store.dart';
import '../../domain/entities/game_settings.dart';
import '../../domain/repositories/settings_repository.dart';

class StoredSettingsRepository implements SettingsRepository {
  StoredSettingsRepository(this._store)
    : _current = GameSettings(
        music: _store.readBool(_music, fallback: _defaults.music),
        sound: _store.readBool(_sound, fallback: _defaults.sound),
        vibration: _store.readBool(_vibration, fallback: _defaults.vibration),
        damageNumbers: _store.readBool(
          _damageNumbers,
          fallback: _defaults.damageNumbers,
        ),
      );

  static const _defaults = GameSettings();
  static const _music = 'settings.music';
  static const _sound = 'settings.sound';
  static const _vibration = 'settings.vibration';
  static const _damageNumbers = 'settings.damage_numbers';

  final KeyValueStore _store;
  GameSettings _current;

  @override
  GameSettings get current => _current;

  @override
  void save(GameSettings settings) {
    _current = settings;
    _store
      ..write(_music, settings.music)
      ..write(_sound, settings.sound)
      ..write(_vibration, settings.vibration)
      ..write(_damageNumbers, settings.damageNumbers);
  }
}
