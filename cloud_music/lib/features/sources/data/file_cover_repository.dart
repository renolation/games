import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;

import '../../../core/covers/cover_ref.dart';
import '../../../core/covers/cover_repository.dart';
import '../../library/domain/entities/media_key.dart';
import '../domain/music_source.dart';

/// Ảnh bìa lưu thành file. Giới hạn số ảnh tải cùng lúc vì server phải thu nhỏ
/// ảnh mỗi lần được hỏi.
class FileCoverRepository implements CoverRepository {
  FileCoverRepository({
    required this._directory,
    required this._http,
    required this._sourceOf,
    required this._localCover,
  });

  static const maxParallel = 6;
  static const _retryAfter = Duration(minutes: 2);

  final Directory _directory;
  final http.Client _http;
  final ServerSource? Function(String accountId) _sourceOf;

  /// Ảnh nằm trong file nhạc của máy. Null khi file không có ảnh.
  final Future<Uint8List?> Function(String coverId, {required int pixels})
  _localCover;

  final _pending = <String, Future<File?>>{};
  final _failedAt = <String, DateTime>{};
  final _waiting = Queue<Completer<void>>();
  int _active = 0;

  @override
  Future<File?> file(CoverRef ref, CoverSize size) {
    final path =
        '${_directory.path}/${ref.accountId}/'
        '${sha1.convert(utf8.encode(ref.coverId))}_${size.pixels}';
    // Hàm trả về void: nếu trả về chính Future vừa gỡ ra thì nó tự chờ mình.
    return _pending[path] ??= _file(path, ref, size).whenComplete(() {
      _pending.remove(path);
    });
  }

  Future<File?> _file(String path, CoverRef ref, CoverSize size) async {
    final file = File(path);
    if (await file.exists()) return file;
    final failedAt = _failedAt[path];
    if (failedAt != null && DateTime.now().difference(failedAt) < _retryAfter) {
      return null;
    }
    await _acquire();
    try {
      final bytes = ref.accountId == MediaKey.localAccountId
          ? await _localCover(ref.coverId, pixels: size.pixels)
          : await _download(ref, size);
      if (bytes == null) {
        _failedAt[path] = DateTime.now();
        return null;
      }
      await file.parent.create(recursive: true);
      // Ghi ra file tạm trước, để tắt app giữa chừng không để lại ảnh hỏng.
      final part = File('$path.part');
      await part.writeAsBytes(bytes);
      _failedAt.remove(path);
      return await part.rename(path);
    } on Object {
      _failedAt[path] = DateTime.now();
      return null;
    } finally {
      _release();
    }
  }

  Future<Uint8List?> _download(CoverRef ref, CoverSize size) async {
    final source = _sourceOf(ref.accountId);
    if (source == null) return null;
    final response = await _http
        .get(source.coverUri(ref.coverId, size: size.pixels))
        .timeout(const Duration(seconds: 20));
    final type = response.headers['content-type'] ?? '';
    return response.statusCode == 200 && type.startsWith('image/')
        ? response.bodyBytes
        : null;
  }

  Future<void> _acquire() async {
    if (_active < maxParallel) {
      _active++;
      return;
    }
    final turn = Completer<void>();
    _waiting.add(turn);
    await turn.future;
  }

  void _release() {
    // Ảnh xin sau cùng thường là ảnh đang nằm trên màn hình.
    if (_waiting.isNotEmpty) {
      _waiting.removeLast().complete();
    } else {
      _active--;
    }
  }

  @override
  Future<void> removeAccount(String accountId) async {
    final directory = Directory('${_directory.path}/$accountId');
    if (await directory.exists()) await directory.delete(recursive: true);
  }
}
