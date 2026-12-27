import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/platform_providers.dart';
import 'data/android_background_work.dart';
import 'data/android_output_actions.dart';
import 'data/android_photo_converter.dart';
import 'data/stored_last_batch_repository.dart';
import 'domain/entities/last_batch.dart';
import 'domain/entities/photo_format.dart';
import 'domain/repositories/photo_converter.dart';

final photoConverterProvider = Provider<PhotoConverter>(
  (ref) => AndroidPhotoConverter(ref.watch(photoChannelProvider)),
);

final backgroundWorkProvider = Provider<BackgroundWork>(
  (ref) => AndroidBackgroundWork(ref.watch(photoChannelProvider)),
);

final outputActionsProvider = Provider<OutputActions>(
  (ref) => AndroidOutputActions(ref.watch(photoChannelProvider)),
);

final lastBatchRepositoryProvider = Provider<LastBatchRepository>(
  (ref) => StoredLastBatchRepository(ref.watch(preferencesProvider)),
);

final writableFormatsProvider = FutureProvider<List<PhotoFormat>>(
  (ref) => ref.watch(photoConverterProvider).writableFormats(),
);
