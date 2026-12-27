import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The release build is checked too, see `tool/check_release_apk.sh`.
void main() {
  test('only main.dart knows the sample data', () {
    final users = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File &&
            file.path.endsWith('.dart') &&
            !file.path.startsWith('lib/dev/') &&
            RegExp("import '[^']*dev/").hasMatch(file.readAsStringSync()))
          file.path,
    ];
    expect(users, ['lib/main.dart']);
  });

  test('the switch is a constant that release builds turn off', () {
    final main = File('lib/main.dart').readAsStringSync();
    expect(main, contains("const _sampleData ="));
    expect(main, contains("!bool.fromEnvironment('dart.vm.product')"));
  });
}
