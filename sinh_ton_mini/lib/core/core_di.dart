import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'storage/key_value_store.dart';

/// `main` mở kho thật rồi override provider này trước khi vẽ màn đầu tiên.
final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => throw StateError('keyValueStoreProvider must be overridden'),
);

final randomProvider = Provider<Random>((ref) => Random());

final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);
