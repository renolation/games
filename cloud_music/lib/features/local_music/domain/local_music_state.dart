import 'local_music_device.dart';

class LocalMusicState {
  const LocalMusicState({
    required this.isEnabled,
    this.access,
    this.lastScanAt,
  });

  /// Công tắc "This phone" ở màn Nguồn.
  final bool isEnabled;

  /// Null khi chưa hỏi hệ điều hành.
  final MusicAccess? access;

  /// Lần quét trọn vẹn gần nhất. Null khi chưa quét xong lần nào.
  final DateTime? lastScanAt;

  bool get isBlocked => access == MusicAccess.blocked;
  bool get needsAccess => access != null && access != MusicAccess.granted;

  LocalMusicState copyWith({
    bool? isEnabled,
    MusicAccess? access,
    DateTime? Function()? lastScanAt,
  }) => LocalMusicState(
    isEnabled: isEnabled ?? this.isEnabled,
    access: access ?? this.access,
    lastScanAt: lastScanAt == null ? this.lastScanAt : lastScanAt(),
  );

  @override
  bool operator ==(Object other) =>
      other is LocalMusicState &&
      other.isEnabled == isEnabled &&
      other.access == access &&
      other.lastScanAt == lastScanAt;

  @override
  int get hashCode => Object.hash(isEnabled, access, lastScanAt);
}
