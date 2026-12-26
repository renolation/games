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
import '../features/favourites/favourites_di.dart';
import '../features/home_widget/home_widget_di.dart';
import '../features/local_music/data/channel_local_music_device.dart';
import '../features/local_music/domain/local_source.dart';
import '../features/local_music/local_music_di.dart';
import '../features/playback/data/system_media_handler.dart';
import '../features/playback/playback_di.dart';
import '../features/sound/domain/sound_settings.dart';
import '../features/sound/sound_di.dart';
import '../features/sources/data/credential_store.dart';
import '../features/sources/data/drift_account_repository.dart';
import '../features/sources/data/file_cover_repository.dart';
import '../features/sources/sources_di.dart';
import '../shared/widgets/app_logo.dart';

/// Mở mọi thứ cần có trước khi vẽ màn đầu tiên.
Future<ProviderContainer> bootstrap() async {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Figtree',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });

  final database = AppDatabase();
  final client = http.Client();
  final (store, network, directory, accounts, localMusic) = await (
    SharedPreferencesStore.open(),
    ConnectivityNetworkMonitor.open(),
    getApplicationSupportDirectory(),
    DriftAccountRepository.open(
      database,
      const SecureCredentialStore(),
      client,
    ),
    ChannelLocalMusicDevice.open(),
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
      soundCapabilitiesProvider.overrideWithValue(
        defaultTargetPlatform == TargetPlatform.android
            ? SoundCapabilities.android
            : SoundCapabilities.none,
      ),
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
    Future<Uri?>? logo;
    (await SystemMediaHandler.open()).attach(
      controller,
      covers,
      container.read(favouriteRepositoryProvider),
      defaultArt: () => logo ??= _writeLogo(directory),
    );
  } on Object catch (error) {
    debugPrint('Lock screen controls unavailable: $error');
  }
  container.listen(homeWidgetSyncProvider, (_, _) {});
  // Sau khi có dịch vụ phát nền: nút trên widget có thể là thứ vừa mở app.
  await container
      .read(homeWidgetProvider)
      .listen(container.read(homeWidgetPressProvider));
  return container;
}

/// Ghi lại mỗi lần mở app, để bản mới đổi logo thì thông báo đổi theo.
Future<Uri?> _writeLogo(Directory directory) async {
  try {
    return (await LogoCover.writeTo(File('${directory.path}/logo.png'))).uri;
  } on Object {
    // Hết dung lượng: thông báo không có ảnh vẫn dùng được.
    return null;
  }
}
