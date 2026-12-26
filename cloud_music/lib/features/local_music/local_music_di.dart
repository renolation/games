import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/storage/key_value_store.dart';
import '../library/domain/entities/media_key.dart';
import '../library/library_di.dart';
import '../playback/playback_di.dart';
import '../sources/domain/music_source.dart';
import '../sources/sources_di.dart';
import 'domain/local_music_device.dart';
import 'domain/local_music_state.dart';
import 'domain/local_source.dart';

final localMusicDeviceProvider = Provider<LocalMusicDevice>(
  (ref) => throw StateError('localMusicDeviceProvider must be overridden'),
);

const _enabledKey = 'local.enabled';
const _askedKey = 'local.asked';
const _lastScanKey = 'local.lastScanAt';

/// Đổi tên khóa khi bản mới đọc thêm trường (lần này: thể loại, ngày thêm), để
/// máy đã quét rồi cũng quét lại một lần.
const _fingerprintKey = 'local.fingerprint.3';

/// Tìm nguồn theo mã: server, hoặc nhạc trong máy khi công tắc đang bật.
final sourceOfProvider = Provider<MusicSource? Function(String accountId)>((
  ref,
) {
  final accounts = ref.watch(accountRepositoryProvider);
  final store = ref.watch(keyValueStoreProvider);
  final local = LocalSource(ref.watch(localMusicDeviceProvider));
  return (accountId) => accountId != MediaKey.localAccountId
      ? accounts.sourceOf(accountId)
      : store.readBool(_enabledKey, fallback: false)
      ? local
      : null;
});

final localMusicProvider =
    NotifierProvider<LocalMusicNotifier, LocalMusicState>(
      LocalMusicNotifier.new,
    );

class LocalMusicNotifier extends Notifier<LocalMusicState> {
  /// Hộp hỏi quyền làm app tạm dừng rồi chạy lại. Lúc đó `resume` không được
  /// chen vào.
  bool _isAsking = false;

  KeyValueStore get _store => ref.read(keyValueStoreProvider);
  LocalMusicDevice get _device => ref.read(localMusicDeviceProvider);
  bool get _hasServer =>
      ref.read(accountRepositoryProvider).accounts.isNotEmpty;

  @override
  LocalMusicState build() {
    final store = ref.watch(keyValueStoreProvider);
    // Lần đầu có tính năng này: người đã dùng server thì để tắt, thư viện của
    // họ không tự nhiên lẫn thêm bài. Người mới thì bật.
    if (store.read(_enabledKey) is! bool) store.write(_enabledKey, !_hasServer);
    final lastScanAt = store.readIntOrNull(_lastScanKey) ?? 0;
    return LocalMusicState(
      isEnabled: store.readBool(_enabledKey, fallback: false),
      lastScanAt: lastScanAt == 0
          ? null
          : DateTime.fromMillisecondsSinceEpoch(lastScanAt),
    );
  }

  /// Gọi sau khung hình đầu tiên. Người chưa có server được hỏi quyền đúng một
  /// lần; sau đó chỉ hỏi khi họ tự bấm.
  Future<void> start() async {
    if (!state.isEnabled || _isAsking) return;
    var access = await _device.access();
    if (access != MusicAccess.granted &&
        !_hasServer &&
        !_store.readBool(_askedKey, fallback: false)) {
      access = await _ask();
    }
    await _apply(access);
  }

  /// Người dùng quay lại app, có thể vừa đổi quyền hoặc vừa chép nhạc vào.
  Future<void> resume() async {
    if (!state.isEnabled || _isAsking) return;
    await _apply(await _device.access());
  }

  /// Nút xin quyền. Đang tắt thì bật luôn.
  Future<void> allow() async {
    if (_isAsking) return;
    if (!state.isEnabled) _setEnabled(true);
    var access = await _device.access();
    if (access == MusicAccess.blocked) {
      state = state.copyWith(access: access);
      return _device.openSettings();
    }
    if (access != MusicAccess.granted) access = await _ask();
    await _apply(access);
  }

  Future<void> setEnabled({required bool enabled}) =>
      enabled ? allow() : _turnOff();

  Future<void> _turnOff() async {
    _setEnabled(false);
    await ref
        .read(playbackControllerProvider)
        .removeAccount(MediaKey.localAccountId);
    // Đang quét dở thì chờ nó dừng, không thì nó ghi lại những dòng vừa xóa.
    final sync = ref.read(librarySyncProvider);
    await sync.sync(MediaKey.localAccountId);
    // Trong lúc chờ, người dùng có thể đã bật lại.
    if (state.isEnabled) return scan();
    await ref.read(libraryWriterProvider).clear(MediaKey.localAccountId);
    await ref
        .read(coverRepositoryProvider)
        .removeAccount(MediaKey.localAccountId);
    sync.forget(MediaKey.localAccountId);
    _store
      ..write(_fingerprintKey, '')
      ..write(_lastScanKey, 0);
    state = state.copyWith(lastScanAt: () => null);
    if (state.isEnabled) await scan();
  }

  void _setEnabled(bool value) {
    _store.write(_enabledKey, value);
    state = state.copyWith(isEnabled: value);
  }

  Future<MusicAccess> _ask() async {
    _isAsking = true;
    _store.write(_askedKey, true);
    try {
      return await _device.requestAccess();
    } finally {
      _isAsking = false;
    }
  }

  Future<void> _apply(MusicAccess access) async {
    if (!ref.mounted) return;
    state = state.copyWith(access: access);
    if (access != MusicAccess.granted || !state.isEnabled) return;
    try {
      final now = await _device.fingerprint(
        minDuration: LocalSource.minDuration,
      );
      if (now == _store.readString(_fingerprintKey)) return;
    } on Object {
      // Không so được thì cứ quét; lỗi thật sẽ hiện ở lần quét.
    }
    await scan();
  }

  /// Quét lại toàn bộ, kể cả khi không thấy gì đổi.
  Future<void> scan() async {
    if (!state.isEnabled || state.access != MusicAccess.granted) return;
    // Lấy dấu trước khi quét: file chép vào giữa chừng sẽ được quét lần sau.
    String fingerprint;
    try {
      fingerprint = await _device.fingerprint(
        minDuration: LocalSource.minDuration,
      );
    } on Object {
      fingerprint = '';
    }
    final sync = ref.read(librarySyncProvider);
    await sync.sync(MediaKey.localAccountId);
    if (!ref.mounted || !state.isEnabled) return;
    final status = sync.statuses[MediaKey.localAccountId];
    if (status == null || status.isRunning || status.error != null) return;
    final now = ref.read(clockProvider)();
    _store
      ..write(_fingerprintKey, fingerprint)
      ..write(_lastScanKey, now.millisecondsSinceEpoch);
    state = state.copyWith(lastScanAt: () => now);
  }
}
