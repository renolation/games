import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/app/boot.dart';
import 'package:tam_quoc/core/audio/game_audio.dart';
import 'package:tam_quoc/core/constants/app_text_styles.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/storage/key_value_store.dart';
import 'package:tam_quoc/features/ads/ads_di.dart';
import 'package:tam_quoc/features/ads/domain/services/rewarded_video.dart';
import 'package:tam_quoc/features/battle/battle_di.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';
import 'package:tam_quoc/features/heroes/heroes_di.dart';
import 'package:tam_quoc/features/profile/profile_di.dart';
import 'package:tam_quoc/features/tutorial/tutorial_di.dart';

class FakeAudio implements GameAudio {
  final played = <SoundEffect>[];
  final stopped = <SoundEffect>[];
  bool isLoaded = false;

  @override
  Future<void> load() async => isLoaded = true;

  @override
  void play(SoundEffect effect) => played.add(effect);

  @override
  void stop(SoundEffect effect) => stopped.add(effect);

  MusicTrack? music;
  bool isMusicOn = true;

  @override
  void playMusic(MusicTrack track) => music = track;

  @override
  void setMusicEnabled({required bool enabled}) => isMusicOn = enabled;

  @override
  void setEffectsEnabled({required bool enabled}) {}
}

/// Video giả: kết quả do test chọn, không đụng tới SDK quảng cáo.
class FakeVideo implements RewardedVideo {
  VideoResult next = VideoResult.earned;
  int shown = 0;

  /// Đặt vào để giữ video ở trạng thái đang tải.
  Completer<void>? loading;

  @override
  bool needsPrivacyOptions = false;

  @override
  Future<void> prepare() async {}

  @override
  Future<VideoResult> show({required void Function() onEarned}) async {
    await loading?.future;
    shown++;
    if (next == VideoResult.earned) onEarned();
    return next;
  }

  @override
  Future<void> showPrivacyOptions() async {}
}

/// Kho đếm số lần được yêu cầu ghi hết xuống đĩa.
class FlushCountingStore extends MemoryStore {
  FlushCountingStore([super.initial]);

  int flushes = 0;

  @override
  Future<void> flush() async => flushes++;
}

/// Đủ cho một widget dùng chung, không nạp dữ liệu game.
List<Override> widgetOverrides({GameAudio? audio}) => [
  keyValueStoreProvider.overrideWithValue(MemoryStore()),
  gameAudioProvider.overrideWithValue(audio ?? FakeAudio()),
];

/// Cả game với dữ liệu thật và kho trong bộ nhớ. Gọi trong `setUp`, ngoài đồng
/// hồ giả của `testWidgets`.
///
/// Mặc định là người chơi đã có tên, đủ năm tướng và không bị hướng dẫn chen
/// vào. [isNewcomer] cho lần đầu mở app.
Future<List<Override>> testOverrides({
  GameAudio? audio,
  RewardedVideo? video,
  KeyValueStore? store,
  bool isNewcomer = false,
}) async {
  final kept = store ?? MemoryStore();
  final overrides = [
    ...await loadGame(rootBundle, store: kept),
    gameAudioProvider.overrideWithValue(audio ?? FakeAudio()),
    rewardedVideoProvider.overrideWithValue(video ?? FakeVideo()),
  ];
  if (isNewcomer) return overrides;
  final game = ProviderContainer(overrides: overrides);
  if (game.read(profileProvider).name.isEmpty) {
    final heroes = game.read(heroesProvider);
    const team = ['truong_phi', 'trieu_van', 'quach_gia'];
    game.read(gameSaveProvider.notifier).commit((draft) {
      draft
        ..update(rosterSlice, (roster) => roster.recruit(team))
        ..update(
          lineupsSlice,
          (lineups) => lineups.withLineup(
            LineupKind.campaign,
            const Lineup().fill([
              for (final id in ['hoang_trung', 'tieu_kieu', ...team])
                heroes[id]!,
            ]),
          ),
        )
        ..update(profileSlice, (profile) => profile.copyWith(name: 'Thử'))
        ..update(
          tutorialSlice,
          (progress) => progress.copyWith(
            finished: {
              for (final section in game.read(tutorialScriptProvider))
                section.id,
            },
          ),
        );
    });
  }
  game.dispose();
  return [
    ...await loadGame(rootBundle, store: kept),
    gameAudioProvider.overrideWithValue(audio ?? FakeAudio()),
    rewardedVideoProvider.overrideWithValue(video ?? FakeVideo()),
  ];
}

/// Nạp font thật để đo chữ đúng như trên máy.
Future<void> loadGameFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final (family, file) in const [
    (AppTextStyles.bodyFamily, 'PatrickHand-Regular.ttf'),
    (AppTextStyles.displayFamily, 'ProtestRiot-Regular.ttf'),
  ]) {
    await (FontLoader(
      family,
    )..addFont(rootBundle.load('assets/fonts/$file'))).load();
  }
}

void setScreen(
  WidgetTester tester,
  Size size, {
  EdgeInsets padding = EdgeInsets.zero,
}) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1
    ..padding = FakeViewPadding(top: padding.top, bottom: padding.bottom);
  addTearDown(tester.view.reset);
}
