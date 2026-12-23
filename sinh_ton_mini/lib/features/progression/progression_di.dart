import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import 'data/repositories/stored_progress_repository.dart';
import 'domain/repositories/progress_repository.dart';

final progressRepositoryProvider = Provider<ProgressRepository>((ref) {
  final repository = StoredProgressRepository(ref.watch(keyValueStoreProvider));
  ref.onDispose(repository.dispose);
  return repository;
});
