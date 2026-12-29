import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Giữ chiều phụ thuộc ở mục 3 của ../CLAUDE.md. Thêm feature mới thì test này
/// tự kiểm luôn.
void main() {
  final imports = <String, List<String>>{
    for (final file in Directory('lib').listSync(recursive: true))
      if (file is File && file.path.endsWith('.dart'))
        file.path: [
          for (final match in RegExp(
            r"^(?:import|export) '([^']+)'",
            multiLine: true,
          ).allMatches(file.readAsStringSync()))
            _resolve(file.path, match[1]!),
        ],
  };

  void forbid(
    bool Function(String file) applies,
    bool Function(String file, String import) isWrong,
  ) {
    final wrong = [
      for (final MapEntry(key: file, value: targets) in imports.entries)
        if (applies(file))
          for (final target in targets)
            if (isWrong(file, target)) '$file -> $target',
    ];
    expect(wrong, isEmpty);
  }

  bool isPlainDart(String import) =>
      import.startsWith('lib/') || import.startsWith('dart:');

  test('luật và lõi thuần không dùng Flutter hay plugin', () {
    const pureCore = ['entities', 'random', 'time', 'utils'];
    forbid(
      (file) =>
          file.contains('/domain/') ||
          pureCore.any((name) => file.startsWith('lib/core/$name/')),
      (_, import) => !isPlainDart(import) || import == 'dart:ui',
    );
  });

  test('core không biết tới feature và app', () {
    forbid(
      (file) => file.startsWith('lib/core/'),
      (_, import) =>
          import.startsWith('lib/features/') || import.startsWith('lib/app/'),
    );
  });

  test('domain không dùng data và presentation', () {
    forbid(
      (file) => file.contains('/domain/'),
      (_, import) =>
          import.contains('/data/') || import.contains('/presentation/'),
    );
  });

  test('presentation không dùng data', () {
    forbid(
      (file) => file.contains('/presentation/'),
      (_, import) => import.contains('/data/'),
    );
  });

  test('feature không dùng data và presentation của feature khác', () {
    forbid((file) => file.startsWith('lib/features/'), (file, import) {
      if (!import.startsWith('lib/features/')) return false;
      final isOther = file.split('/')[2] != import.split('/')[2];
      return isOther &&
          (import.contains('/data/') || import.contains('/presentation/'));
    });
  });
}

String _resolve(String file, String import) {
  if (import.startsWith('package:tam_quoc/')) {
    return import.replaceFirst('package:tam_quoc/', 'lib/');
  }
  if (import.contains(':')) return import;
  return Uri.parse(file).resolve(import).path;
}
