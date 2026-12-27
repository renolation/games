import 'package:shared_preferences/shared_preferences.dart';

import '../../conversion/domain/entities/conversion_settings.dart';
import '../../conversion/domain/entities/photo_format.dart';
import '../domain/settings_repository.dart';

class StoredSettingsRepository implements SettingsRepository {
  const StoredSettingsRepository(this._preferences);

  final SharedPreferences _preferences;

  @override
  ConversionSettings read() {
    const standard = ConversionSettings();
    final folderUri = _preferences.getString('folder_uri');
    final folderLabel = _preferences.getString('folder_label');
    final format = PhotoFormat.values
        .asNameMap()[_preferences.getString('format')];
    return ConversionSettings(
      format: format?.writer == null ? standard.format : format!,
      quality:
          PhotoQuality.values.asNameMap()[_preferences.getString('quality')] ??
          standard.quality,
      keepName: _preferences.getBool('keep_name') ?? standard.keepName,
      keepDate: _preferences.getBool('keep_date') ?? standard.keepDate,
      keepLocation:
          _preferences.getBool('keep_location') ?? standard.keepLocation,
      folder: folderUri == null || folderLabel == null
          ? standard.folder
          : SaveFolder(label: folderLabel, uri: folderUri),
    );
  }

  @override
  Future<void> write(ConversionSettings s) async {
    await _preferences.setString('format', s.format.name);
    await _preferences.setString('quality', s.quality.name);
    await _preferences.setBool('keep_name', s.keepName);
    await _preferences.setBool('keep_date', s.keepDate);
    await _preferences.setBool('keep_location', s.keepLocation);
    final uri = s.folder.uri;
    if (uri == null) {
      await _preferences.remove('folder_uri');
      await _preferences.remove('folder_label');
    } else {
      await _preferences.setString('folder_uri', uri);
      await _preferences.setString('folder_label', s.folder.label);
    }
  }
}
