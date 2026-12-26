import 'dart:async';
import 'dart:io';

import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../core/core_di.dart';
import '../core/database/app_database.dart';
import '../core/network/connectivity_network_monitor.dart';
import '../core/storage/shared_preferences_store.dart';
import '../features/downloads/downloads_di.dart';
import '../features/local_music/data/channel_local_music_device.dart';
import '../features/local_music/domain/local_source.dart';
import '../features/local_music/local_music_di.dart';
import '../features/playback/data/system_media_handler.dart';
import '../features/playback/playback_di.dart';
import '../features/sound/data/channel_sound_probe.dart';
import '../features/sound/sound_di.dart';
import '../features/sources/data/credential_store.dart';
import '../features/sources/data/drift_account_repository.dart';
import '../features/sources/data/file_cover_repository.dart';
import '../features/sources/sources_di.dart';

/// Mở mọi thứ cần có trước khi vẽ màn đầu tiên.
Future<ProviderContainer> bootstrap() async {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Figtree',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });

  final database = AppDatabase();
  final client = http.Client();
  final (store, network, directory, accounts, localMusic, sound) = await (
    SharedPreferencesStore.open(),
    ConnectivityNetworkMonitor.open(),
    getApplicationSupportDirectory(),
    DriftAccountRepository.open(
      database,
      const SecureCredentialStore(),
      client,
    ),
    ChannelLocalMusicDevice.open(),
    probeSound(),
  ).wait;
  final covers = FileCoverRepository(
    directory: Directory('${directory.path}/covers'),
    http: client,
    sourceOf: accounts.sourceOf,
    localCover: (coverId, {required pixels}) =>
        localMusic.cover(LocalSource.songIdOfCover(coverId), pixels: pixels),
  );

  final container = ProviderContainer(
    // Lỗi được báo cho người dùng ngay, họ tự bấm thử lại.
    retry: (_, _) => null,
    overrides: <Override>[
      keyValueStoreProvider.overrideWithValue(store),
      databaseProvider.overrideWithValue(database),
      networkMonitorProvider.overrideWithValue(network),
      httpClientProvider.overrideWithValue(client),
      supportDirectoryProvider.overrideWithValue(directory),
      coverRepositoryProvider.overrideWithValue(covers),
      accountRepositoryProvider.overrideWithValue(accounts),
      localMusicDeviceProvider.overrideWithValue(localMusic),
      soundCapabilitiesProvider.overrideWithValue(sound),
    ],
  );

  final controller = container.read(playbackControllerProvider);
  // Đối chiếu file đã tải trước, để hàng đợi khôi phục biết bài nào có sẵn.
  await container.read(fileDownloadsProvider).start();
  await controller.restore();
  container.listen(soundSyncProvider, (_, _) {});
  try {
    // Báo cho hệ điều hành đây là app nhạc: app khác phát thì nhường nhau.
    final session = await AudioSession.instance;
    await session.configure(const AudioSessionConfiguration.music());
    (await SystemMediaHandler.open()).attach(controller, covers);
  } on Object catch (error) {
    debugPrint('Lock screen controls unavailable: $error');
  }
  return container;
}
