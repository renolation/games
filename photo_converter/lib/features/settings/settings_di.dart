import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/platform_providers.dart';
import '../conversion/domain/entities/conversion_settings.dart';
import 'data/stored_settings_repository.dart';
import 'domain/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => StoredSettingsRepository(ref.watch(preferencesProvider)),
);

final settingsProvider = NotifierProvider<SettingsNotifier, ConversionSettings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<ConversionSettings> {
  @override
  ConversionSettings build() => ref.watch(settingsRepositoryProvider).read();

  Future<void> change(ConversionSettings settings) {
    state = settings;
    return ref.read(settingsRepositoryProvider).write(settings);
  }
}
