import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/storage/key_value_store.dart';
import 'domain/app_settings.dart';

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<AppSettings> {
  static const _theme = 'settings.theme';
  static const _prepareNext = 'settings.prepareNext';
  static const _wifiOnly = 'settings.wifiOnly';
  static const _sendPlays = 'settings.sendPlays';

  @override
  AppSettings build() {
    final store = ref.watch(keyValueStoreProvider);
    const defaults = AppSettings();
    return AppSettings(
      theme:
          AppThemeMode.values.asNameMap()[store.readString(_theme)] ??
          defaults.theme,
      prepareNext: store.readBool(_prepareNext, fallback: defaults.prepareNext),
      wifiOnly: store.readBool(_wifiOnly, fallback: defaults.wifiOnly),
      sendPlays: store.readBool(_sendPlays, fallback: defaults.sendPlays),
    );
  }

  void setTheme(AppThemeMode value) =>
      _save(_theme, value.name, state.copyWith(theme: value));

  void setPrepareNext({required bool enabled}) =>
      _save(_prepareNext, enabled, state.copyWith(prepareNext: enabled));

  void setWifiOnly({required bool enabled}) =>
      _save(_wifiOnly, enabled, state.copyWith(wifiOnly: enabled));

  void setSendPlays({required bool enabled}) =>
      _save(_sendPlays, enabled, state.copyWith(sendPlays: enabled));

  void _save(String key, Object value, AppSettings next) {
    state = next;
    ref.read(keyValueStoreProvider).write(key, value);
  }
}
