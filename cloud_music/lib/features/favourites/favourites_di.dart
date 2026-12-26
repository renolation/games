import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../library/domain/entities/media_key.dart';
import '../sources/sources_di.dart';
import 'data/drift_favourite_repository.dart';
import 'domain/favourite_repository.dart';

final favouriteRepositoryProvider = Provider<FavouriteRepository>(
  (ref) => DriftFavouriteRepository(
    db: ref.watch(databaseProvider),
    sourceOf: ref.watch(accountRepositoryProvider).sourceOf,
    now: ref.watch(clockProvider),
  ),
);

final _favouriteKeysProvider = StreamProvider<Set<MediaKey>>(
  (ref) => ref.watch(favouriteRepositoryProvider).watchKeys(),
);

final isFavouriteProvider = Provider.autoDispose.family<bool, MediaKey>(
  (ref, key) => ref.watch(
    _favouriteKeysProvider.select((keys) => keys.value?.contains(key) ?? false),
  ),
);
