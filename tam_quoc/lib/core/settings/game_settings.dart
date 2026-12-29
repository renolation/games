import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core_di.dart';

/// Tùy chọn của máy, không thuộc tiến trình: chơi lại từ đầu vẫn giữ nguyên.
/// Tên enum được ghi xuống máy nên không đổi khi đã phát hành.
enum GameSetting {
  sound(isOnByDefault: true),
  music(isOnByDefault: true),
  vibration(isOnByDefault: false),
  film(isOnByDefault: true);

  const GameSetting({required this.isOnByDefault});

  final bool isOnByDefault;

  String get _key => 'setting.$name';
}

/// Các tùy chọn đang bật.
final settingsProvider = NotifierProvider<GameSettings, Set<GameSetting>>(
  GameSettings.new,
);

class GameSettings extends Notifier<Set<GameSetting>> {
  @override
  Set<GameSetting> build() {
    final store = ref.watch(keyValueStoreProvider);
    return {
      for (final setting in GameSetting.values)
        if (switch (store.read(setting._key)) {
          final bool saved => saved,
          _ => setting.isOnByDefault,
        })
          setting,
    };
  }

  void toggle(GameSetting setting) {
    final isOn = !state.contains(setting);
    ref.read(keyValueStoreProvider).write(setting._key, isOn);
    state = {...state}..remove(setting);
    if (isOn) state = {...state, setting};
  }
}

/// Rung nhẹ, chỉ khi người chơi bật.
final hapticsProvider = Provider<void Function()>((ref) {
  final isOn = ref.watch(settingsProvider).contains(GameSetting.vibration);
  return () {
    if (isOn) HapticFeedback.mediumImpact();
  };
});
