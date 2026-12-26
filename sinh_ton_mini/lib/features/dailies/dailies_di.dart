import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../progression/progression_di.dart';
import 'data/repositories/stored_dailies_repository.dart';
import 'domain/repositories/dailies_repository.dart';

final dailiesRepositoryProvider = Provider<DailiesRepository>((ref) {
  final progress = ref.watch(progressRepositoryProvider);
  final repository = StoredDailiesRepository(
    ref.watch(keyValueStoreProvider),
    clock: ref.watch(clockProvider),
    random: ref.watch(randomProvider),
    // Thưởng nhiệm vụ và rương cộng thẳng vào xu người chơi.
    grantCoins: (coins) => progress.save(progress.current.addCoins(coins)),
  );
  ref.onDispose(repository.dispose);
  return repository;
});
