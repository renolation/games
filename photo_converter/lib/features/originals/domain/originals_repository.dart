enum TrashOutcome { moved, declined, failed }

abstract interface class OriginalsRepository {
  /// Those of [uris] that this phone can put in its trash. Empty on phones
  /// without a system trash.
  Future<List<String>> trashable(List<String> uris);

  /// Asks the user through the system, then moves the photos to the trash.
  /// Nothing is ever deleted for good.
  Future<TrashOutcome> moveToTrash(List<String> uris);
}
