import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Đưa giấy phép OFL của hai font vào màn Giấy phép mã nguồn mở.
void registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in const [
      ('Patrick Hand', 'PatrickHand-OFL.txt'),
      ('Protest Riot', 'ProtestRiot-OFL.txt'),
    ]) {
      yield LicenseEntryWithLineBreaks([
        name,
      ], await rootBundle.loadString('assets/fonts/$file'));
    }
  });
}
