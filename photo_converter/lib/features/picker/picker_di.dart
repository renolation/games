import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/platform/platform_providers.dart';
import 'data/android_photo_picker.dart';
import 'domain/repositories/photo_picker.dart';

/// Google Play may refuse the permission to read the whole library. Then this
/// is turned off with `--dart-define=PHOTO_LIBRARY=false`, the permissions
/// leave the manifest, and the other ways to choose photos remain.
const libraryEnabled = bool.fromEnvironment(
  'PHOTO_LIBRARY',
  defaultValue: true,
);

final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => AndroidPhotoPicker(ref.watch(photoChannelProvider)),
);
