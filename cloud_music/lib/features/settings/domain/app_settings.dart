enum AppThemeMode { light, dark, system }

class AppSettings {
  const AppSettings({
    this.theme = AppThemeMode.system,
    this.prepareNext = true,
    this.wifiOnly = true,
    this.sendPlays = false,
  });

  final AppThemeMode theme;
  final bool prepareNext;
  final bool wifiOnly;
  final bool sendPlays;

  AppSettings copyWith({
    AppThemeMode? theme,
    bool? prepareNext,
    bool? wifiOnly,
    bool? sendPlays,
  }) => AppSettings(
    theme: theme ?? this.theme,
    prepareNext: prepareNext ?? this.prepareNext,
    wifiOnly: wifiOnly ?? this.wifiOnly,
    sendPlays: sendPlays ?? this.sendPlays,
  );
}
