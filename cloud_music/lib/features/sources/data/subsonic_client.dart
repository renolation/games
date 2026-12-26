import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../domain/entities/credentials.dart';
import '../domain/entities/source_exception.dart';

typedef Json = Map<String, Object?>;

/// Gọi Subsonic API 1.16.1 và đổi mọi lỗi thành [SourceException].
class SubsonicClient {
  SubsonicClient({
    required this.baseUrl,
    required this._credentials,
    required this._http,
    Random? random,
  }) : _random = random ?? Random.secure();

  static const apiVersion = '1.16.1';
  static const clientName = 'CloudMusic';
  static const _timeout = Duration(seconds: 20);
  static const _isolateThreshold = 100 * 1024;

  final Uri baseUrl;
  final Credentials _credentials;
  final http.Client _http;
  final Random _random;

  String? get userName => switch (_credentials) {
    PasswordCredentials(:final userName) => userName,
    ApiKeyCredentials() => null,
  };

  Uri uri(String method, [Map<String, Object> params = const {}]) =>
      baseUrl.replace(
        pathSegments: [...baseUrl.pathSegments, 'rest', '$method.view'],
        queryParameters: {
          for (final MapEntry(:key, :value) in params.entries)
            key: value is Iterable<Object>
                ? [for (final item in value) '$item']
                : '$value',
          ..._auth(),
          'v': apiVersion,
          'c': clientName,
          'f': 'json',
        },
      );

  Map<String, String> _auth() {
    switch (_credentials) {
      case PasswordCredentials(:final userName, :final password):
        final salt = List.generate(
          12,
          (_) => _random.nextInt(36).toRadixString(36),
        ).join();
        return {
          'u': userName,
          't': md5.convert(utf8.encode('$password$salt')).toString(),
          's': salt,
        };
      case ApiKeyCredentials(:final apiKey):
        return {'apiKey': apiKey};
    }
  }

  /// Trả về phần bên trong `subsonic-response`.
  Future<Json> call(
    String method, [
    Map<String, Object> params = const {},
    Duration timeout = _timeout,
  ]) async {
    final http.Response response;
    try {
      response = await _http.get(uri(method, params)).timeout(timeout);
    } on HandshakeException {
      throw const SourceException(SourceErrorKind.certificate);
    } on TlsException {
      throw const SourceException(SourceErrorKind.certificate);
    } on Object {
      // Không giữ lỗi gốc: nội dung của nó chứa URL có token.
      throw const SourceException(SourceErrorKind.unreachable);
    }
    return _parse(response);
  }

  Future<Json> _parse(http.Response response) async {
    final Object? body;
    try {
      body = response.bodyBytes.length > _isolateThreshold
          ? await compute(_decode, response.bodyBytes)
          : _decode(response.bodyBytes);
    } on FormatException {
      throw SourceException(_kindOfStatus(response.statusCode));
    }
    if (body case {'subsonic-response': final Map<String, Object?> envelope}) {
      if (envelope['status'] == 'ok') return envelope;
      final code = switch (envelope['error']) {
        {'code': final num code} => code.toInt(),
        _ => 0,
      };
      throw SourceException(_kindOfCode(code));
    }
    throw SourceException(_kindOfStatus(response.statusCode));
  }

  static Object? _decode(Uint8List bytes) => jsonDecode(utf8.decode(bytes));

  static SourceErrorKind _kindOfStatus(int status) => switch (status) {
    401 || 403 => SourceErrorKind.notAllowed,
    502 || 503 || 504 => SourceErrorKind.unreachable,
    >= 500 => SourceErrorKind.server,
    _ => SourceErrorKind.notSubsonic,
  };

  static SourceErrorKind _kindOfCode(int code) => switch (code) {
    20 || 30 => SourceErrorKind.unsupportedVersion,
    40 => SourceErrorKind.credentials,
    41 || 42 || 43 => SourceErrorKind.tokenUnsupported,
    44 => SourceErrorKind.apiKey,
    50 || 60 => SourceErrorKind.notAllowed,
    70 => SourceErrorKind.notFound,
    _ => SourceErrorKind.server,
  };
}
