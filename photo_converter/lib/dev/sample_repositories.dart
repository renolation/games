import 'dart:async';

import '../features/conversion/domain/entities/conversion_result.dart';
import '../features/conversion/domain/entities/conversion_settings.dart';
import '../features/conversion/domain/entities/photo_format.dart';
import '../features/conversion/domain/entities/source_photo.dart';
import '../features/conversion/domain/repositories/photo_converter.dart';
import '../features/limits/domain/entities/plan.dart';
import '../features/limits/domain/repositories/plan_store.dart';
import '../features/limits/domain/services/rewarded_ads.dart';
import '../features/originals/domain/originals_repository.dart';
import '../features/picker/domain/entities/library_access.dart';
import '../features/picker/domain/repositories/photo_picker.dart';
import 'sample_world.dart';

class SamplePhotoPicker implements PhotoPicker {
  const SamplePhotoPicker(this._world);

  final SampleWorld _world;

  @override
  Future<LibraryAccess> access() async => _world.access;

  @override
  Future<LibraryAccess> requestAccess() async => _world.access = _world.answer;

  @override
  Future<void> openSystemSettings() async => _world.access = LibraryAccess.full;

  @override
  Future<List<SourcePhoto>> library() async => _world.library;

  @override
  Future<List<SourcePhoto>?> pick(PhotoSource source) async => switch (source) {
    PhotoSource.library ||
    PhotoSource.folder => _world.photos(PhotoFormat.tiff, _world.photoCount),
    PhotoSource.files => _world.photos(PhotoFormat.psd, 3),
    PhotoSource.picker => _world.photos(PhotoFormat.jpg, 5),
  };
}

class SampleConverter implements PhotoConverter {
  SampleConverter(this._world);

  static const _fullAfter = 9;

  final SampleWorld _world;
  final _tried = <String>{};
  int _saved = 0;

  @override
  Future<void> cleanUp() async {}

  @override
  Future<List<String>> existingNames(SaveFolder folder) async => const [];

  @override
  Future<List<PhotoFormat>> writableFormats() async => PhotoFormat.outputs;

  @override
  Future<ConversionResult> convert(
    SourcePhoto photo, {
    required String outputName,
    required ConversionSettings settings,
  }) async {
    await Future<void>.delayed(
      Duration(milliseconds: _world.photoCount > 50 ? 120 : 400),
    );
    final number = int.parse(photo.uri.split(':').last);
    if (_world.storageFull && _saved >= _fullAfter) {
      // As if the user made room before going on.
      _saved = 0;
      _world.storageFull = false;
      return FailedPhoto(photo, FailureReason.storageFull);
    }
    if (_world.someFail) {
      if (number % 24 == 6) return FailedPhoto(photo, FailureReason.damaged);
      if (number % 24 == 12) return FailedPhoto(photo, FailureReason.tooLarge);
      if (number % 24 == 17 && _tried.add(photo.uri)) {
        return FailedPhoto(photo, FailureReason.notOnPhone);
      }
    }
    _saved++;
    final factor = switch (settings.format) {
      PhotoFormat.jpg => 1.9,
      PhotoFormat.webp => 0.9,
      PhotoFormat.heic => 1.0,
      _ => 6.0,
    };
    return ConvertedPhoto(
      photo,
      uri: 'converted:$number',
      name: outputName,
      sizeBytes: (photo.sizeBytes * factor).round(),
      dateKept: settings.keepDate && settings.format.keepsMetadata,
      locationKept: settings.keepLocation && settings.format.keepsMetadata,
      firstFrameOnly: photo.format == PhotoFormat.gif,
    );
  }
}

class SampleBackgroundWork implements BackgroundWork {
  const SampleBackgroundWork(this._world);

  final SampleWorld _world;

  @override
  Future<bool> start({required int total}) async => _world.backgroundAllowed;

  @override
  Future<void> progress(int done, int total) async {}

  @override
  Future<void> stop() async {}

  @override
  Stream<void> get stopRequests => const Stream.empty();
}

class SampleOutputActions implements OutputActions {
  const SampleOutputActions();

  @override
  Future<SaveFolder?> chooseFolder() async =>
      const SaveFolder(label: 'Documents/Work', uri: 'sample:folder');

  @override
  Future<bool> openFolder(SaveFolder folder, {String? photoUri}) async => false;

  @override
  Future<bool> share(List<String> uris, String mimeType) async => false;
}

class SampleOriginals implements OriginalsRepository {
  const SampleOriginals(this._world);

  final SampleWorld _world;

  @override
  Future<List<String>> trashable(List<String> uris) async => [
    for (final uri in uris)
      if (!_world.trashed.contains(uri)) uri,
  ];

  @override
  Future<TrashOutcome> moveToTrash(List<String> uris) async {
    _world.trashed.addAll(uris);
    return TrashOutcome.moved;
  }
}

class SampleAds implements RewardedAds {
  const SampleAds(this._world);

  final SampleWorld _world;

  @override
  Future<void> prepare() async {}

  @override
  Future<AdOutcome> show() => Future.delayed(
    const Duration(milliseconds: 1200),
    () => _world.adOutcome,
  );

  @override
  Future<bool> needsPrivacyOptions() async => true;

  @override
  Future<void> showPrivacyOptions() async {}
}

class SamplePlanStore implements PlanStore {
  const SamplePlanStore(this._world);

  final SampleWorld _world;

  @override
  Stream<PlanKind> get activations => const Stream.empty();

  @override
  Future<List<Plan>> plans() async => !_world.storeReachable
      ? const []
      : const [
          Plan(kind: PlanKind.lifetime, price: r'$9.99', rawPrice: 9.99),
          Plan(kind: PlanKind.yearly, price: r'$5.99', rawPrice: 5.99),
          Plan(kind: PlanKind.monthly, price: r'$1.99', rawPrice: 1.99),
        ];

  @override
  Future<PurchaseOutcome> buy(PlanKind kind) => Future.delayed(
    const Duration(milliseconds: 800),
    () => PurchaseOutcome.bought,
  );

  @override
  Future<Set<PlanKind>?> owned() async => _world.storeReachable ? {} : null;
}
