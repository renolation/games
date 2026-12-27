import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'core/analytics/analytics.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Không chờ: nút trên widget mở app mà không có màn hình, và lúc đó Android
  // không bao giờ trả lời lệnh này.
  unawaited(
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
  );
  unawaited(Analytics.start());
  final container = await bootstrap();
  runApp(
    UncontrolledProviderScope(container: container, child: const MusicApp()),
  );
}
