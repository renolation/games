import 'package:flutter/services.dart';

import '../../../core/platform/photo_channel.dart';
import '../domain/originals_repository.dart';

class AndroidOriginalsRepository implements OriginalsRepository {
  const AndroidOriginalsRepository(this._channel);

  /// Android refuses larger requests.
  static const _limit = 2000;

  final PhotoChannel _channel;

  @override
  Future<List<String>> trashable(List<String> uris) async {
    try {
      final found = await _channel.strings('trashable', {'uris': uris});
      return found.take(_limit).toList();
    } on PlatformException {
      return const [];
    }
  }

  @override
  Future<TrashOutcome> moveToTrash(List<String> uris) async {
    try {
      final name = await _channel.call<String>('moveToTrash', {'uris': uris});
      return TrashOutcome.values.asNameMap()[name] ?? TrashOutcome.failed;
    } on PlatformException {
      return TrashOutcome.failed;
    }
  }
}
