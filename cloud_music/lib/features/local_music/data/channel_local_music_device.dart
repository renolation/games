import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';

import '../../sources/domain/entities/source_exception.dart';
import '../domain/local_music_device.dart';
import '../domain/local_song.dart';

/// Gọi sang Kotlin (MediaStore) và Swift (thư mục Documents của app).
class ChannelLocalMusicDevice implements LocalMusicDevice {
  ChannelLocalMusicDevice(this._base, {this.canReadSidecars = true});

  static const channel = MethodChannel('com.renolation.music/local_music');
  static const _noAccess = 'no_access';

  final Uri _base;

  @override
  final bool canReadSidecars;

  static Future<LocalMusicDevice> open() async => ChannelLocalMusicDevice(
    Platform.isIOS
        // iOS đổi đường dẫn này sau mỗi lần cập nhật app, nên id chỉ giữ phần
        // tính từ đây trở đi.
        ? (await getApplicationDocumentsDirectory()).uri
        : Uri.parse('content://media/external/audio/media/'),
    canReadSidecars: await _canReadSidecars(),
  );

  static Future<bool> _canReadSidecars() async {
    try {
      return await channel.invokeMethod<bool>('canReadSidecars') ?? true;
    } on PlatformException {
      return true;
    } on MissingPluginException {
      return true;
    }
  }

  @override
  Uri uriOf(String songId) => _base.replace(
    pathSegments: [
      ..._base.pathSegments.where((segment) => segment.isNotEmpty),
      ...songId.split('/'),
    ],
  );

  @override
  Future<MusicAccess> access() => _access('access');

  @override
  Future<MusicAccess> requestAccess() => _access('requestAccess');

  Future<MusicAccess> _access(String method) async {
    try {
      final name = await channel.invokeMethod<String>(method);
      return MusicAccess.values.asNameMap()[name] ?? MusicAccess.denied;
    } on PlatformException {
      return MusicAccess.denied;
    } on MissingPluginException {
      return MusicAccess.denied;
    }
  }

  @override
  Future<void> openSettings() async {
    try {
      await channel.invokeMethod<void>('openSettings');
    } on PlatformException {
      // Máy không có trang cài đặt cho app: nút không làm gì, không có cách khác.
    }
  }

  @override
  Future<List<LocalSong>> songs({
    required String? after,
    required int limit,
    required Duration minDuration,
  }) => _scan(() async {
    final rows = await channel.invokeListMethod<Map<Object?, Object?>>(
      'songs',
      {
        'after': after,
        'limit': limit,
        'minDurationMs': minDuration.inMilliseconds,
      },
    );
    return [for (final row in rows!) songOf(row)];
  });

  @override
  Future<String> fingerprint({required Duration minDuration}) => _scan(
    () async => (await channel.invokeMethod<String>('fingerprint', {
      'minDurationMs': minDuration.inMilliseconds,
    }))!,
  );

  /// Mọi lỗi phải thành `SourceException`: coi lỗi là "không có bài nào" sẽ
  /// xóa sạch thư viện của người dùng.
  Future<T> _scan<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on PlatformException catch (error) {
      throw SourceException(
        error.code == _noAccess
            ? SourceErrorKind.phoneAccess
            : SourceErrorKind.phoneScan,
      );
    } on Object {
      throw const SourceException(SourceErrorKind.phoneScan);
    }
  }

  @override
  Future<Uint8List?> cover(String songId, {required int pixels}) async {
    try {
      return await channel.invokeMethod<Uint8List>('cover', {
        'id': songId,
        'pixels': pixels,
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<Uint8List> read(
    String songId, {
    required int offset,
    required int length,
  }) async {
    try {
      return await channel.invokeMethod<Uint8List>('read', {
            'id': songId,
            'offset': offset,
            'length': length,
          }) ??
          Uint8List(0);
    } on PlatformException {
      return Uint8List(0);
    } on MissingPluginException {
      return Uint8List(0);
    }
  }

  @override
  Future<Uint8List?> sidecarLyrics(String songId) async {
    try {
      return await channel.invokeMethod<Uint8List>('sidecarLyrics', {
        'id': songId,
      });
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static LocalSong songOf(Map<Object?, Object?> row) {
    int? number(String key) => switch (row[key]) {
      final int value when value > 0 => value,
      _ => null,
    };
    String? text(String key) => switch (row[key]) {
      final String value when value.trim().isNotEmpty => value.trim(),
      _ => null,
    };
    DateTime? time(String key) => switch (number(key)) {
      final int value => DateTime.fromMillisecondsSinceEpoch(value),
      null => null,
    };
    final bitRate = number('bitRate');
    final rawTrack = number('track');
    // MediaStore gộp số đĩa vào số bài: đĩa 2 bài 5 là 2005.
    final isPacked = rawTrack != null && rawTrack >= 1000;
    final trackNo = isPacked ? rawTrack % 1000 : rawTrack;
    return LocalSong(
      id: row['id']! as String,
      title: text('title') ?? '',
      duration: Duration(milliseconds: number('durationMs') ?? 0),
      artist: _known(text('artist')),
      album: _known(text('album')),
      albumArtist: _known(text('albumArtist')),
      albumId: text('albumId'),
      folder: text('folder'),
      // Không cắt khoảng trắng: tên file có thể bắt đầu hay kết thúc bằng nó.
      path: row['path'] as String?,
      discNo:
          _leadingNumber(text('disc')) ?? (isPacked ? rawTrack ~/ 1000 : null),
      trackNo: trackNo == 0 ? null : trackNo,
      year: number('year'),
      genre: _known(text('genre')),
      suffix: text('suffix')?.toLowerCase(),
      sizeBytes: number('sizeBytes'),
      bitRate: bitRate == null ? null : (bitRate / 1000).round(),
      sampleRate: number('sampleRate'),
      bitDepth: number('bitDepth'),
      addedAt: time('addedAtMs'),
      modifiedAt: time('modifiedAtMs'),
    );
  }

  /// `MediaStore.UNKNOWN_STRING`.
  static String? _known(String? value) => value == '<unknown>' ? null : value;

  /// Tag số đĩa có thể là "2" hoặc "2/3".
  static int? _leadingNumber(String? value) {
    final number = int.tryParse(value?.split('/').first.trim() ?? '');
    return number == null || number <= 0 ? null : number;
  }
}
