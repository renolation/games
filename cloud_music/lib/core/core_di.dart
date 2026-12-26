import 'dart:io';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import 'covers/cover_repository.dart';
import 'database/app_database.dart';
import 'network/network_monitor.dart';
import 'storage/key_value_store.dart';

Never _missing(String name) =>
    throw StateError('$name must be overridden at startup');

// Những thứ phải mở bất đồng bộ: `bootstrap` mở trước rồi override.
final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => _missing('keyValueStoreProvider'),
);
final databaseProvider = Provider<AppDatabase>(
  (ref) => _missing('databaseProvider'),
);
final networkMonitorProvider = Provider<NetworkMonitor>(
  (ref) => _missing('networkMonitorProvider'),
);
final httpClientProvider = Provider<http.Client>(
  (ref) => _missing('httpClientProvider'),
);
final coverRepositoryProvider = Provider<CoverRepository>(
  (ref) => _missing('coverRepositoryProvider'),
);

/// Thư mục riêng của app, không bị hệ điều hành tự dọn.
final supportDirectoryProvider = Provider<Directory>(
  (ref) => _missing('supportDirectoryProvider'),
);

final randomProvider = Provider<Random>((ref) => Random());
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
