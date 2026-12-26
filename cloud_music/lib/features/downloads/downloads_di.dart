import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../library/domain/entities/media_key.dart';
import '../lyrics/lyrics_di.dart';
import '../settings/settings_di.dart';
import '../sources/sources_di.dart';
import 'data/file_download_repository.dart';
import 'domain/download_item.dart';
import 'domain/download_repository.dart';

final fileDownloadsProvider = Provider<FileDownloadRepository>((ref) {
  final repository = FileDownloadRepository(
    db: ref.watch(databaseProvider),
    directory: Directory('${ref.watch(supportDirectoryProvider).path}/music'),
    http: ref.watch(httpClientProvider),
    network: ref.watch(networkMonitorProvider),
    sourceOf: ref.watch(accountRepositoryProvider).sourceOf,
    isWifiOnly: () => ref.read(settingsProvider).wifiOnly,
    now: ref.watch(clockProvider),
    onDownloaded: (track) =>
        unawaited(ref.read(lyricsRepositoryProvider).prefetch(track)),
  );
  ref
    ..listen(
      settingsProvider.select((s) => s.wifiOnly),
      (_, _) => repository.refresh(),
    )
    ..onDispose(repository.dispose);
  return repository;
});

final downloadRepositoryProvider = Provider<DownloadRepository>(
  (ref) => ref.watch(fileDownloadsProvider),
);

final downloadsProvider = StreamProvider<List<DownloadItem>>(
  (ref) => ref.watch(downloadRepositoryProvider).watchAll(),
);

final downloadHoldProvider =
    NotifierProvider<DownloadHoldNotifier, DownloadHold>(
      DownloadHoldNotifier.new,
    );

class DownloadHoldNotifier extends Notifier<DownloadHold> {
  @override
  DownloadHold build() {
    final repository = ref.watch(downloadRepositoryProvider);
    final subscription = repository.holds.listen((next) => state = next);
    ref.onDispose(subscription.cancel);
    return repository.hold;
  }
}

/// Trạng thái tải theo từng bài, để danh sách bài tra nhanh.
final downloadStatusesProvider = Provider<Map<MediaKey, DownloadStatus>>(
  (ref) => {
    for (final item
        in ref.watch(downloadsProvider).value ?? const <DownloadItem>[])
      item.track.key: item.status,
  },
);

final downloadStatusProvider = Provider.autoDispose
    .family<DownloadStatus?, MediaKey>(
      (ref, key) =>
          ref.watch(downloadStatusesProvider.select((all) => all[key])),
    );
