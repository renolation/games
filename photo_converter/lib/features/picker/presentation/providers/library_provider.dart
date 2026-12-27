import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../conversion/domain/entities/source_photo.dart';
import '../../domain/entities/library_access.dart';
import '../../picker_di.dart';

/// What the app may see of the photo library.
class LibraryState {
  const LibraryState(this.access, [this.photos = const []]);

  final LibraryAccess access;

  /// Newest first. Empty without access.
  final List<SourcePhoto> photos;

  bool get isOpen =>
      access == LibraryAccess.full || access == LibraryAccess.limited;
}

final libraryProvider =
    AsyncNotifierProvider.autoDispose<LibraryNotifier, LibraryState>(
      LibraryNotifier.new,
      retry: (_, _) => null,
    );

class LibraryNotifier extends AsyncNotifier<LibraryState> {
  @override
  Future<LibraryState> build() async =>
      _load(await ref.watch(photoPickerProvider).access());

  Future<LibraryState> _load(LibraryAccess access) async {
    final state = LibraryState(access);
    if (!state.isOpen) return state;
    return LibraryState(access, await ref.read(photoPickerProvider).library());
  }

  /// Shows the system question, for access or for more photos.
  Future<void> request() async {
    final next = await AsyncValue.guard(
      () async => _load(await ref.read(photoPickerProvider).requestAccess()),
    );
    if (ref.mounted) state = next;
  }

  /// Looks again after the app was left, for example for the settings.
  Future<void> refresh() async {
    if (state.isLoading) return;
    final next = await AsyncValue.guard(
      () async => _load(await ref.read(photoPickerProvider).access()),
    );
    if (ref.mounted) state = next;
  }
}
