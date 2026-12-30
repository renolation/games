import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'audio/flame_game_audio.dart';
import 'audio/game_audio.dart';
import 'drawing/hero_art.dart';
import 'entities/activity.dart';
import 'entities/daily_use.dart';
import 'entities/resource_bag.dart';
import 'random/game_random.dart';
import 'storage/game_save.dart';
import 'storage/key_value_store.dart';
import 'storage/prefixed_store.dart';
import 'storage/save_document.dart';
import 'time/game_day.dart';

/// `main` mở kho thật rồi override provider này trước khi vẽ màn đầu tiên.
final keyValueStoreProvider = Provider<KeyValueStore>(
  (ref) => throw StateError('keyValueStoreProvider must be overridden'),
);

/// Ngăn mở lúc khởi động, xem [saveScopeProvider]. App đổi khi có tài khoản.
final initialScopeProvider = Provider<String?>((ref) => '');

/// Ngăn chứa bản lưu của nhân vật đang chơi. Chuỗi rỗng là bản lưu không thuộc
/// tài khoản nào; null khi chưa vào nhân vật nào.
final saveScopeProvider = NotifierProvider<SaveScope, String?>(SaveScope.new);

class SaveScope extends Notifier<String?> {
  @override
  String? build() => ref.watch(initialScopeProvider);

  void open(String? scope) => state = scope;
}

/// Kho riêng của nhân vật đang chơi. Tùy chọn của máy thì nằm ở
/// [keyValueStoreProvider].
final playerStoreProvider = Provider<KeyValueStore>((ref) {
  final scope = ref.watch(saveScopeProvider);
  // Chưa vào nhân vật nào thì không được đụng tới bản lưu nào.
  if (scope == null) return MemoryStore();
  final store = ref.watch(keyValueStoreProvider);
  return scope.isEmpty ? store : PrefixedStore(store, scope);
});

final saveDocumentProvider = Provider<SaveDocument>(
  (ref) => SaveDocument(ref.watch(playerStoreProvider)),
);

final gameSaveProvider = NotifierProvider<GameSave, SaveSnapshot>(GameSave.new);

/// Tài nguyên của người chơi. Mọi feature đều cộng trừ nên để ở lõi.
const walletSlice = SaveSlice<ResourceBag>(
  'wallet',
  decode: ResourceBag.fromJson,
  encode: _encodeBag,
);

Map<String, Object?> _encodeBag(ResourceBag bag) => bag.toJson();

final walletProvider = Provider<ResourceBag>(
  (ref) => ref.watch(gameSaveProvider.select((save) => save.read(walletSlice))),
);

/// Đếm việc đã làm, cho nhiệm vụ và phúc lợi.
const activitySlice = SaveSlice<ActivityLog>(
  'activity',
  decode: ActivityLog.fromJson,
  encode: _encodeActivity,
);

Map<String, Object?> _encodeActivity(ActivityLog log) => log.toJson();

final activityProvider = Provider<ActivityLog>(
  (ref) => ref
      .watch(gameSaveProvider.select((save) => save.read(activitySlice)))
      .at(ref.watch(todayProvider)),
);

/// Ghi một việc vừa làm vào [SaveDraft] đang mở.
typedef ActivityTracker = void Function(
  SaveDraft draft,
  Activity activity, [
  int count,
]);

final activityTrackerProvider = Provider<ActivityTracker>(
  (ref) => (draft, activity, [count = 1]) {
    draft.update(
      activitySlice,
      (log) => log.add(activity, count, GameDay.of(ref.read(clockProvider)())),
    );
    ref.read(activityListenerProvider)(draft, activity);
  },
);

/// Feature khác muốn biết ngay một việc vừa làm, trong cùng lần lưu. App nối
/// với cửa hàng nạp.
final activityListenerProvider = Provider<void Function(SaveDraft, Activity)>(
  (ref) => (_, _) {},
);

/// Các lượt trong ngày của mọi feature.
const dailySlice = SaveSlice<DailyUse>(
  'daily',
  decode: DailyUse.fromJson,
  encode: _encodeDaily,
);

Map<String, Object?> _encodeDaily(DailyUse use) => use.toJson();

final dailyProvider = Provider<DailyUse>(
  (ref) => ref
      .watch(gameSaveProvider.select((save) => save.read(dailySlice)))
      .at(ref.watch(todayProvider)),
);

/// Ghi thêm một lượt trong ngày vào [SaveDraft] đang mở.
typedef DailyMarker = void Function(SaveDraft draft, String key, [int count]);

final dailyMarkerProvider = Provider<DailyMarker>(
  (ref) =>
      (draft, key, [count = 1]) => draft.update(
        dailySlice,
        (use) => use.add(key, GameDay.of(ref.read(clockProvider)()), count),
      ),
);

/// Hôm nay theo lịch của máy. App làm mới khi mở lại và lúc qua 0 giờ.
final todayProvider = Provider<GameDay>((ref) {
  final now = ref.watch(clockProvider)();
  final midnight = DateTime(now.year, now.month, now.day + 1);
  final timer = Timer(midnight.difference(now), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  return GameDay.of(now);
});

/// Danh sách hình tướng có trong app, `main` nạp trước khi vẽ màn đầu tiên.
final heroArtProvider = Provider<HeroArt>((ref) => const HeroArt({}));

/// Mọi nơi cần giờ hiện tại đọc từ đây để test đổi được giờ.
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

/// Nguồn ngẫu nhiên chung. Mỗi trận tạo [GameRandom] riêng từ một hạt giống.
final randomProvider = Provider<GameRandom>(
  (ref) => GameRandom(ref.watch(clockProvider)().microsecondsSinceEpoch),
);

final gameAudioProvider = Provider<GameAudio>((ref) => FlameGameAudio());
