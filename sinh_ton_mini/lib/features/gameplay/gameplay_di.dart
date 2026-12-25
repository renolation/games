import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import 'data/repositories/stored_checkpoint_repository.dart';
import 'domain/repositories/checkpoint_repository.dart';

/// Nơi duy nhất nối interface lưu ván dở với bản cài đặt dùng shared_preferences.
final checkpointRepositoryProvider = Provider<CheckpointRepository>(
  (ref) => StoredCheckpointRepository(ref.watch(keyValueStoreProvider)),
);
