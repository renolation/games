import 'dart:async';
import 'dart:math';

import 'package:flame/flame.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/core/audio/game_audio.dart';
import 'package:sinh_ton_mini/core/core_di.dart';
import 'package:sinh_ton_mini/core/storage/key_value_store.dart';
import 'package:sinh_ton_mini/features/ads/ads_di.dart';
import 'package:sinh_ton_mini/features/ads/domain/entities/ad_status.dart';
import 'package:sinh_ton_mini/features/ads/domain/services/ad_service.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/balance.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/entities/enemy_type.dart';
import 'package:sinh_ton_mini/features/gameplay/domain/rig/rig_def.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/skin.dart';
import 'package:sinh_ton_mini/features/settings/settings_di.dart';

/// Quảng cáo giả: đang hiện cho tới khi test gọi [earn] hoặc [close].
class FakeAdService implements AdService {
  FakeAdService({bool ready = true})
    : _status = AdStatus(
        canRequestAds: ready,
        rewardedReady: ready,
        appOpenReady: ready,
      );

  final _changes = StreamController<AdStatus>.broadcast(sync: true);
  AdStatus _status;
  Completer<bool>? _open;
  void Function()? _onEarned;
  int rewardedShown = 0;
  int interstitialsShown = 0;
  int appOpensShown = 0;

  @override
  AdStatus get status => _status;

  set status(AdStatus next) {
    _status = next;
    _changes.add(next);
  }

  @override
  Stream<AdStatus> get changes => _changes.stream;

  @override
  Future<void> start() async {}

  @override
  Future<bool> showRewarded({required void Function() onEarned}) {
    rewardedShown++;
    _onEarned = onEarned;
    return _show();
  }

  @override
  Future<bool> showInterstitial() {
    if (!status.canRequestAds) return Future.value(false);
    interstitialsShown++;
    return _show();
  }

  @override
  Future<bool> showAppOpen() {
    if (!status.appOpenReady) return Future.value(false);
    appOpensShown++;
    return _show();
  }

  Future<bool> _show() {
    status = status.copyWith(isShowing: true);
    return (_open = Completer<bool>()).future;
  }

  void earn() => _onEarned?.call();

  void close({bool shown = true}) {
    status = status.copyWith(isShowing: false);
    _open?.complete(shown);
    _open = null;
  }

  @override
  Future<void> showPrivacyOptions() async {}
}

class FakeAudio implements GameAudio {
  final played = <SoundEffect>[];
  bool isMusicPlaying = false;

  @override
  Future<void> load() async {}

  @override
  void play(SoundEffect effect) => played.add(effect);

  @override
  void setMusicPlaying({required bool playing}) => isMusicPlaying = playing;
}

/// Gọi trong `setUpAll`: giải mã ảnh cần thời gian thật, mà `testWidgets` chạy
/// bằng đồng hồ giả nên game sẽ kẹt ở bước tải nếu ảnh chưa có sẵn trong cache.
Future<void> preloadGameImages() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  Flame.images.prefix = '';
  await Flame.images.loadAll([
    for (final skin in Skin.values) ...[skin.characterAsset, skin.bulletAsset],
    for (final type in EnemyType.values) ...[
      type.idleAsset,
      type.shootAsset,
      type.hurtAsset,
      type.projectileAsset,
    ],
    ...Balance.bossAssets,
    ...Balance.groundAssets,
  ]);
  // Nạp sẵn rig và các lớp của từng nhân vật để onLoad không phải đọc đĩa.
  Flame.assets.prefix = '';
  for (final skin in Skin.values) {
    final rig = RigDef.fromJson(await Flame.assets.readJson(skin.rigJson));
    await Flame.images.loadAll([
      for (final layer in rig.layers) '${skin.rigDir}${layer.image}',
    ]);
  }
  // Rig của muỗi (các lớp cánh) cho ba trạng thái.
  final batRig = RigDef.fromJson(
    await Flame.assets.readJson('assets/enemies/rig/bat_idle/rig.json'),
  );
  for (final state in const ['idle', 'shoot', 'hurt']) {
    await Flame.images.loadAll([
      for (final layer in batRig.layers)
        'assets/enemies/rig/bat_$state/${layer.image}',
    ]);
  }
}

List<Override> testOverrides({
  Map<String, Object> stored = const {},
  KeyValueStore? store,
  AdService? ads,
  GameAudio? audio,
  DateTime Function()? now,
}) => [
  keyValueStoreProvider.overrideWithValue(store ?? MemoryStore(stored)),
  randomProvider.overrideWithValue(Random(1)),
  adServiceProvider.overrideWithValue(ads ?? FakeAdService()),
  bannerAdProvider.overrideWithValue(const Text('banner')),
  gameAudioProvider.overrideWithValue(audio ?? FakeAudio()),
  if (now != null) clockProvider.overrideWithValue(now),
];
