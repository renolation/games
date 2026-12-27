import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/source_photo.dart';

/// Photos the user chose for the next batch, without doubles.
final selectionProvider =
    NotifierProvider<SelectionNotifier, List<SourcePhoto>>(
      SelectionNotifier.new,
    );

class SelectionNotifier extends Notifier<List<SourcePhoto>> {
  @override
  List<SourcePhoto> build() => const [];

  void set(Iterable<SourcePhoto> photos) =>
      state = List.unmodifiable({...photos});
}
