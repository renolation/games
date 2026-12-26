import 'dart:convert';
import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_music/core/covers/cover_ref.dart';
import 'package:cloud_music/core/covers/cover_repository.dart';
import 'package:cloud_music/core/network/network_monitor.dart';
import 'package:cloud_music/features/library/domain/entities/album.dart';
import 'package:cloud_music/features/library/domain/entities/media_key.dart';
import 'package:cloud_music/features/library/domain/entities/track.dart';
import 'package:cloud_music/features/local_music/domain/local_music_device.dart';
import 'package:cloud_music/features/local_music/domain/local_song.dart';
import 'package:cloud_music/features/lyrics/domain/entities/lyrics.dart';
import 'package:cloud_music/features/playback/domain/audio_engine.dart';
import 'package:cloud_music/features/playlists/domain/entities/remote_playlist.dart';
import 'package:cloud_music/features/sound/domain/profile_file_picker.dart';
import 'package:cloud_music/features/sound/domain/sound_format.dart';
import 'package:cloud_music/features/sound/domain/sound_output.dart';
import 'package:cloud_music/features/sources/domain/entities/server_info.dart';
import 'package:cloud_music/features/sources/domain/entities/source_exception.dart';
import 'package:cloud_music/features/sources/domain/music_source.dart';

Track track(
  String id, {
  String account = 'a',
  String? title,
  String artist = 'Mira Solen',
  String album = 'Harbour Lights',
  String? albumId = 'al1',
  int? disc,
  int? no,
  int seconds = 200,
  int? size,
  String? cover,
  String? suffix,
  int? bitDepth,
  int? sampleRate,
  String? genre,
  DateTime? added,
  double? gain,
  int? serverPlays,
  DateTime? serverPlayed,
  String? path,
}) => Track(
  key: MediaKey(account, id),
  title: title ?? 'Song $id',
  artist: artist,
  albumTitle: album,
  albumId: albumId,
  discNo: disc,
  trackNo: no,
  duration: Duration(seconds: seconds),
  sizeBytes: size,
  coverId: cover,
  suffix: suffix,
  bitDepth: bitDepth,
  sampleRate: sampleRate,
  genre: genre,
  addedAt: added,
  gain: gain,
  serverPlays: serverPlays,
  serverPlayedAt: serverPlayed,
  path: path,
);

Album album(
  String id, {
  String account = 'a',
  String title = 'Harbour Lights',
  String artist = 'Mira Solen',
  int? year,
  DateTime? added,
  String? cover,
}) => Album(
  key: MediaKey(account, id),
  title: title,
  artist: artist,
  year: year,
  addedAt: added,
  coverId: cover,
);

class FakeNetwork implements NetworkMonitor {
  FakeNetwork([this._current = NetworkKind.wifi]);

  final _changes = StreamController<NetworkKind>.broadcast(sync: true);
  NetworkKind _current;

  @override
  NetworkKind get current => _current;
  @override
  Stream<NetworkKind> get changes => _changes.stream;

  void set(NetworkKind kind) {
    _current = kind;
    _changes.add(kind);
  }
}

class FakeEngine implements AudioEngine {
  final _statuses = StreamController<EngineStatus>.broadcast(sync: true);
  final _advanced = StreamController<void>.broadcast(sync: true);
  final _failures = StreamController<EngineFailure>.broadcast(sync: true);

  final loads = <({Uri source, Duration position, bool play})>[];
  Uri? next;
  double speed = 1;

  /// Mở bài nào cũng lỗi khi hàm này trả về true.
  bool Function(Uri source) failsOn = (_) => false;
  EngineFailure failure = EngineFailure.other;

  @override
  bool canPlayDsd = true;

  @override
  EngineStatus status = const EngineStatus();

  @override
  Stream<EngineStatus> get statuses => _statuses.stream;
  @override
  Stream<void> get advanced => _advanced.stream;
  @override
  Stream<EngineFailure> get failures => _failures.stream;

  void emit(
    EnginePhase phase, {
    bool? playing,
    Duration? position,
    Duration duration = const Duration(seconds: 200),
  }) {
    status = EngineStatus(
      phase: phase,
      isPlaying: playing ?? status.isPlaying,
      position: position ?? status.position,
      duration: duration,
    );
    _statuses.add(status);
  }

  /// Hết bài, bộ phát tự sang bài đã chuẩn bị.
  void advance() {
    next = null;
    status = const EngineStatus(phase: EnginePhase.ready, isPlaying: true);
    _advanced.add(null);
  }

  void fail() {
    status = const EngineStatus();
    _failures.add(failure);
  }

  @override
  Future<void> load(
    Uri source, {
    required Duration position,
    required bool play,
  }) async {
    loads.add((source: source, position: position, play: play));
    next = null;
    if (failsOn(source)) return fail();
    status = EngineStatus(
      phase: EnginePhase.ready,
      isPlaying: play,
      position: position,
      duration: const Duration(seconds: 200),
    );
  }

  @override
  Future<void> setNext(Uri? source) async => next = source;
  @override
  Future<void> play() async => emit(status.phase, playing: true);
  @override
  Future<void> pause() async => emit(status.phase, playing: false);
  @override
  Future<void> seek(Duration position) async =>
      emit(status.phase, position: position);
  @override
  Future<void> setSpeed(double speed) async => this.speed = speed;
  @override
  Future<void> stop() async => status = const EngineStatus();
}

class FakeSoundOutput implements SoundOutput {
  final _refusals = StreamController<void>.broadcast();
  final profiles = <SoundProfile>[];
  SoundProfile get last => profiles.last;

  void refuse() => _refusals.add(null);

  @override
  Stream<void> get highResolutionRefusals => _refusals.stream;
  @override
  Future<void> applySound(SoundProfile profile) async => profiles.add(profile);
}

class FakeProfilePicker implements ProfileFilePicker {
  ({String name, Uint8List bytes})? _file;

  void answer(String name, String text) =>
      _file = (name: name, bytes: utf8.encode(text));
  void cancel() => _file = null;

  @override
  Future<({String name, Uint8List bytes})?> pick() async => _file;
}

class FakeSoundFormat implements SoundFormatReader {
  SoundFormat? fileFormat;
  SoundFormat? outputFormat;

  @override
  Future<SoundFormat?> file(Uri source) async => fileFormat;
  @override
  Future<SoundFormat?> output() async => outputFormat;
}

class FakeServer implements ServerSource {
  FakeServer({this.accountId = 'a'});

  @override
  final String accountId;
  @override
  bool get canBeEmpty => false;
  List<LibraryPage> pages = const [];

  /// Ném lỗi sau khi đã trả hết [pages].
  SourceErrorKind? failure;
  bool isReachable = true;
  final playlists = <String, List<String>>{};
  final names = <String, String>{};

  /// Theo id bài hát. Không có thì bài đó không có lời.
  final lyrics = <String, Lyrics>{};
  int lyricsRequests = 0;

  @override
  Uri streamUri(String trackId, {bool transcode = false}) =>
      Uri.parse('https://x/$trackId${transcode ? '.mp3' : ''}');
  @override
  Uri coverUri(String coverId, {required int size}) =>
      Uri.parse('https://x/cover/$coverId');

  @override
  Future<ServerInfo> ping() async {
    if (!isReachable) throw const SourceException(SourceErrorKind.unreachable);
    return const ServerInfo(product: 'navidrome', userName: 'mira');
  }

  @override
  Stream<LibraryPage> fetchLibrary() async* {
    yield* Stream.fromIterable(pages);
    if (failure case final kind?) throw SourceException(kind);
  }

  @override
  Future<List<RemotePlaylist>> fetchPlaylists() async => [
    for (final id in playlists.keys) await fetchPlaylist(id),
  ];

  @override
  Future<RemotePlaylist> fetchPlaylist(String id) async {
    final ids =
        playlists[id] ??
        (throw const SourceException(SourceErrorKind.notFound));
    return RemotePlaylist(
      id: id,
      name: names[id] ?? id,
      readOnly: false,
      songCount: ids.length,
      duration: Duration(minutes: ids.length),
      trackIds: [...ids],
    );
  }

  @override
  Future<String> createPlaylist(String name, List<String> trackIds) async {
    final id = 'p${playlists.length + 1}';
    playlists[id] = [...trackIds];
    names[id] = name;
    return id;
  }

  @override
  Future<void> addToPlaylist(String id, List<String> trackIds) async =>
      playlists[id]!.addAll(trackIds);
  @override
  Future<void> removeFromPlaylist(String id, int index) async =>
      playlists[id]!.removeAt(index);
  @override
  Future<void> renamePlaylist(String id, String name) async => names[id] = name;
  @override
  Future<void> deletePlaylist(String id) async => playlists.remove(id);
  @override
  Future<Lyrics?> fetchLyrics(Track track) async {
    lyricsRequests++;
    if (!isReachable) throw const SourceException(SourceErrorKind.unreachable);
    return lyrics[track.key.id];
  }

  /// Lượt nghe đã nhận, theo id bài.
  final played = <String>[];

  @override
  Future<void> reportPlayed(String trackId, DateTime at) async {
    if (!isReachable) throw const SourceException(SourceErrorKind.unreachable);
    played.add(trackId);
  }

  final starred = <String, DateTime?>{};

  /// Mọi lệnh gắn hoặc bỏ sao đã nhận.
  final starCalls = <(String, bool)>[];

  /// Chặn trước khi trả lời, để bấm thêm trong lúc đang gửi.
  Future<void>? starGate;

  @override
  Future<Map<String, DateTime?>> fetchFavourites() async {
    final answer = {...starred};
    await starGate;
    if (!isReachable) throw const SourceException(SourceErrorKind.unreachable);
    return answer;
  }

  @override
  Future<void> setFavourite(String trackId, {required bool isFavourite}) async {
    starCalls.add((trackId, isFavourite));
    await starGate;
    if (!isReachable) throw const SourceException(SourceErrorKind.unreachable);
    isFavourite ? starred[trackId] = null : starred.remove(trackId);
  }
}

LocalSong localSong(
  String id, {
  String? title,
  String? artist = 'Mira Solen',
  String? album = 'Harbour Lights',
  String? albumArtist,
  String? albumId = '7',
  String? folder = 'Music',
  int? no,
  int seconds = 200,
  DateTime? added,
  String suffix = 'mp3',
  String? path,
}) => LocalSong(
  id: id,
  title: title ?? 'Song $id',
  duration: Duration(seconds: seconds),
  artist: artist,
  album: album,
  albumArtist: albumArtist,
  albumId: albumId,
  folder: folder,
  path: path,
  trackNo: no,
  suffix: suffix,
  addedAt: added,
  modifiedAt: DateTime.fromMillisecondsSinceEpoch(1000),
);

/// Điện thoại giả: đổi quyền và danh sách bài tùy ý.
class FakeDevice implements LocalMusicDevice {
  FakeDevice({this.files = const [], this.current = MusicAccess.granted});

  List<LocalSong> files;
  @override
  bool canReadSidecars = true;
  MusicAccess current;

  /// Người dùng chọn gì trong hộp hỏi quyền.
  MusicAccess answer = MusicAccess.granted;
  SourceErrorKind? failure;

  /// Chặn trước mỗi trang, để bước vào giữa lúc đang quét.
  Future<void>? gate;
  int requests = 0;
  int settingsOpened = 0;
  int scans = 0;

  @override
  Future<MusicAccess> access() async => current;

  @override
  Future<MusicAccess> requestAccess() async {
    requests++;
    return current = answer;
  }

  @override
  Future<void> openSettings() async => settingsOpened++;

  void _check() {
    if (current != MusicAccess.granted) {
      throw const SourceException(SourceErrorKind.phoneAccess);
    }
    if (failure case final kind?) throw SourceException(kind);
  }

  @override
  Future<List<LocalSong>> songs({
    required String? after,
    required int limit,
    required Duration minDuration,
  }) async {
    if (after == null) scans++;
    await gate;
    _check();
    final from = after == null
        ? 0
        : files.indexWhere((song) => song.id == after) + 1;
    return files.skip(from).take(limit).toList();
  }

  @override
  Future<String> fingerprint({required Duration minDuration}) async {
    _check();
    return files.map((song) => song.id).join(',');
  }

  @override
  Future<Uint8List?> cover(String songId, {required int pixels}) async => null;

  /// Nội dung file theo id bài.
  Map<String, Uint8List> contents = {};
  Map<String, Uint8List> sidecars = {};

  @override
  Future<Uint8List> read(
    String songId, {
    required int offset,
    required int length,
  }) async {
    final content = contents[songId] ?? Uint8List(0);
    return Uint8List.sublistView(
      content,
      offset.clamp(0, content.length),
      (offset + length).clamp(0, content.length),
    );
  }

  @override
  Future<Uint8List?> sidecarLyrics(String songId) async => sidecars[songId];

  @override
  Uri uriOf(String songId) => Uri.parse('content://media/$songId');
}

class FakeCovers implements CoverRepository {
  FakeCovers([this.files = const {}]);

  final Map<String, File> files;

  @override
  Future<File?> file(CoverRef ref, CoverSize size) async => files[ref.coverId];
  @override
  Future<void> removeAccount(String accountId) async {}
}

/// Chờ các việc bất đồng bộ đang dở chạy xong.
Future<void> settle([int times = 20]) async {
  for (var i = 0; i < times; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}
