import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uses the real font: the one tests come with is far wider.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  final font = FontLoader('Archivo')
    ..addFont(rootBundle.load('assets/fonts/Archivo.ttf'));
  await font.load();
  await testMain();
}
