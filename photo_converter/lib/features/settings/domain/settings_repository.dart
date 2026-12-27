import '../../conversion/domain/entities/conversion_settings.dart';

abstract interface class SettingsRepository {
  ConversionSettings read();
  Future<void> write(ConversionSettings settings);
}
