import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../../../core/storage/key_value_store.dart';
import '../../library/domain/entities/track.dart';
import '../domain/entities/lyrics.dart';
import '../domain/lrc.dart';
import '../domain/online_lyrics.dart';
import 'lyrics_cache.dart';

/// Hỏi lời ở lrclib.net, theo https://lrclib.net/docs. Chỉ gửi tên bài, ca sĩ,
/// album và độ dài.
class LrclibLyrics implements OnlineLyrics {
  LrclibLyrics({
    required this._http,
    required this._cache,
    required this._store,
    required this._random,
    required this._now,
    this._wait = Future<void>.delayed,
  });

  /// Khóa của bộ nhớ tạm: theo nội dung đã gửi, nên hai bản của cùng một bài
  /// chỉ hỏi một lần.
  static const _source = 'lrclib';
  static const _pausedUntil = 'lyrics.pausedUntil';
  static const _headers = {'User-Agent': 'MusicPlayerApp/1.0'};

  /// Người khác có thể thêm lời sau.
  static const _recheckMissingAfter = Duration(days: 7);
  static const _timeout = Duration(seconds: 10);

  /// Dịch vụ yêu cầu gửi lần lượt và cách nhau một chút.
  static const _gap = Duration(milliseconds: 300);

  /// Bảo chờ ngắn hơn mức này thì chờ luôn rồi hỏi lại một lần.
  static const _shortWait = Duration(seconds: 3);
  static const _defaultPause = Duration(minutes: 1);
  static const _maxPause = Duration(days: 1);

  final http.Client _http;
  final LyricsCache _cache;
  final KeyValueStore _store;
  final Random _random;
  final DateTime Function() _now;
  final Future<void> Function(Duration) _wait;
  Future<void> _queue = Future.value();

  @override
  Future<Lyrics?> find(Track track, {required bool Function() isWanted}) async {
    final query = _queryOf(track);
    if (query == null) return null;
    final id = jsonEncode(query.values.toList());
    final saved = await _cache.read(_source, id);
    if (saved != null &&
        (saved.lyrics != null ||
            _now().difference(saved.checkedAt) < _recheckMissingAfter)) {
      return saved.lyrics;
    }
    final turn = _queue.then((_) async {
      if (!isWanted()) return null;
      final lyrics = await _ask(query, isWanted);
      await _cache.write(_source, id, lyrics, _now());
      return lyrics;
    });
    _queue = turn.then((_) {}, onError: (_) {}).then((_) => _wait(_gap));
    return turn;
  }

  /// Null khi thiếu tên bài hoặc ca sĩ: không có hai thứ đó thì không hỏi được.
  static Map<String, String>? _queryOf(Track track) {
    final (title, artist) = (track.title.trim(), track.artist.trim());
    if (title.isEmpty || artist.isEmpty) return null;
    final seconds = (track.duration.inMilliseconds / 1000).round();
    return {
      'track_name': title,
      'artist_name': artist,
      if (track.albumTitle.trim() case final album when album.isNotEmpty)
        'album_name': album,
      if (seconds >= 1 && seconds <= 3600) 'duration': '$seconds',
    };
  }

  Future<Lyrics?> _ask(
    Map<String, String> query,
    bool Function() isWanted,
  ) async {
    final pausedUntil = _store.readIntOrNull(_pausedUntil) ?? 0;
    if (_now().millisecondsSinceEpoch < pausedUntil) {
      throw const LyricsServiceBusy();
    }
    var response = await _get(query);
    if (_isBusy(response)) {
      final pause = _pauseOf(response);
      if (pause > _shortWait) _stop(pause);
      await _wait(pause);
      // Đã sang bài khác thì không hỏi lại nữa.
      if (!isWanted()) throw const LyricsServiceBusy();
      response = await _get(query);
      if (_isBusy(response)) _stop(_pauseOf(response));
    }
    return switch (response.statusCode) {
      HttpStatus.ok => _read(response),
      // 400: bài có thông tin mà dịch vụ không nhận, hỏi lại cũng vậy.
      HttpStatus.notFound || HttpStatus.badRequest => null,
      final code => throw HttpException('LRCLIB answered $code'),
    };
  }

  Future<http.Response> _get(Map<String, String> query) async {
    final request =
        http.Request('GET', Uri.https('lrclib.net', '/api/get', query))
          ..headers.addAll(_headers)
          // Tên bài chỉ được gửi tới đúng nơi đã nói với người dùng.
          ..followRedirects = false;
    return http.Response.fromStream(await _http.send(request).timeout(_timeout))
        .timeout(_timeout);
  }

  static bool _isBusy(http.Response response) =>
      response.statusCode == HttpStatus.tooManyRequests ||
      response.statusCode == HttpStatus.serviceUnavailable;

  /// Cộng thêm tới 30% ngẫu nhiên, để nhiều máy không hỏi lại cùng lúc.
  Duration _pauseOf(http.Response response) {
    final value = response.headers['retry-after']?.trim() ?? '';
    var pause = _defaultPause;
    if (int.tryParse(value) case final seconds? when seconds >= 0) {
      pause = Duration(seconds: min(seconds, _maxPause.inSeconds));
    } else if (value.isNotEmpty) {
      try {
        final left = HttpDate.parse(value).difference(_now());
        pause = left.isNegative ? Duration.zero : left;
      } on Exception {
        // Không đọc được thì chờ theo mức mặc định.
      }
    }
    if (pause > _maxPause) pause = _maxPause;
    return pause * (1 + _random.nextDouble() * 0.3);
  }

  /// Ghi lại, để đóng app rồi mở lại vẫn chờ đủ.
  Never _stop(Duration pause) {
    _store.write(_pausedUntil, _now().add(pause).millisecondsSinceEpoch);
    throw const LyricsServiceBusy();
  }

  static Lyrics? _read(http.Response response) {
    final json = jsonDecode(utf8.decode(response.bodyBytes));
    if (json is! Map<String, Object?>) {
      throw const FormatException('LRCLIB sent something else');
    }
    return Lyrics.pick([
      for (final key in ['syncedLyrics', 'plainLyrics'])
        if (json[key] case final String text) parseLrc(text),
    ]);
  }
}
