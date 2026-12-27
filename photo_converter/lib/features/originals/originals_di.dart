import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/platform_providers.dart';
import 'data/android_originals_repository.dart';
import 'domain/originals_repository.dart';

final originalsRepositoryProvider = Provider<OriginalsRepository>(
  (ref) => AndroidOriginalsRepository(ref.watch(photoChannelProvider)),
);
