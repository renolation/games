import 'dart:async';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../core/database/app_database.dart';
import '../domain/entities/credentials.dart';
import '../domain/entities/server_account.dart';
import '../domain/entities/server_info.dart';
import '../domain/entities/source_exception.dart';
import '../domain/music_source.dart';
import '../domain/repositories/account_repository.dart';
import 'credential_store.dart';
import 'subsonic_client.dart';
import 'subsonic_source.dart';

class DriftAccountRepository implements AccountRepository {
  DriftAccountRepository._(this._db, this._credentials, this._http);

  final AppDatabase _db;
  final CredentialStore _credentials;
  final http.Client _http;
  final _sources = <String, ServerSource>{};
  final _changes = StreamController<List<ServerAccount>>.broadcast();
  StreamSubscription<List<AccountRow>>? _subscription;
  List<ServerAccount> _accounts = const [];

  static Future<DriftAccountRepository> open(
    AppDatabase db,
    CredentialStore credentials,
    http.Client client,
  ) async {
    final repository = DriftAccountRepository._(db, credentials, client);
    await repository._load();
    return repository;
  }

  Future<void> _load() async {
    final rows = await _query.get();
    _accounts = rows.map(_toAccount).toList();
    for (final account in _accounts) {
      try {
        final credentials = await _credentials.read(account.id);
        if (credentials != null) {
          _sources[account.id] = _source(
            account.id,
            account.baseUrl,
            credentials,
          );
        }
      } on Object {
        // Kho bảo mật hỏng, ví dụ sau khi khôi phục máy. Thư viện và nhạc đã
        // tải vẫn dùng được; người dùng cần xóa server rồi thêm lại.
        debugPrint('Could not read the sign-in of a server');
      }
    }
    _subscription = _query.watch().skip(1).listen((rows) {
      _accounts = rows.map(_toAccount).toList();
      _changes.add(_accounts);
    });
  }

  SimpleSelectStatement<$AccountsTable, AccountRow> get _query =>
      _db.select(_db.accounts)..orderBy([(a) => OrderingTerm.asc(a.id)]);

  @override
  List<ServerAccount> get accounts => _accounts;

  @override
  Stream<List<ServerAccount>> get changes => _changes.stream;

  @override
  ServerSource? sourceOf(String accountId) => _sources[accountId];

  @override
  Future<ServerInfo> check(Uri baseUrl, Credentials credentials) =>
      _source('', baseUrl, credentials).ping();

  @override
  Future<ServerAccount> add(Uri baseUrl, Credentials credentials) async {
    final info = await check(baseUrl, credentials);
    final userName = info.userName ?? '';
    if (_accounts.any((a) => a.baseUrl == baseUrl && a.userName == userName)) {
      throw const SourceException(SourceErrorKind.alreadyAdded);
    }
    // Tăng dần theo thời gian để danh sách giữ thứ tự thêm vào.
    final id =
        '${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}'
        '${Random().nextInt(1296).toRadixString(36).padLeft(2, '0')}';
    final account = ServerAccount(
      id: id,
      name: baseUrl.host,
      baseUrl: baseUrl,
      userName: userName,
      product: info.product,
    );
    await _credentials.write(id, credentials);
    _sources[id] = _source(id, baseUrl, credentials);
    await _db
        .into(_db.accounts)
        .insert(
          AccountsCompanion.insert(
            id: id,
            name: account.name,
            baseUrl: '$baseUrl',
            userName: userName,
            product: info.product,
          ),
        );
    _accounts = [..._accounts.where((a) => a.id != id), account];
    return account;
  }

  @override
  Future<void> remove(String accountId) async {
    _sources.remove(accountId);
    await _credentials.delete(accountId);
    await _db.transaction(() async {
      await (_db.delete(
        _db.accounts,
      )..where((t) => t.id.equals(accountId))).go();
      await (_db.delete(
        _db.albums,
      )..where((t) => t.accountId.equals(accountId))).go();
      await (_db.delete(
        _db.tracks,
      )..where((t) => t.accountId.equals(accountId))).go();
      await (_db.delete(
        _db.playlists,
      )..where((t) => t.accountId.equals(accountId))).go();
      await (_db.delete(
        _db.playlistTracks,
      )..where((t) => t.accountId.equals(accountId))).go();
      await (_db.delete(
        _db.trackLyrics,
      )..where((t) => t.accountId.equals(accountId))).go();
      await (_db.delete(
        _db.favourites,
      )..where((t) => t.accountId.equals(accountId))).go();
      await (_db.delete(
        _db.playStats,
      )..where((t) => t.accountId.equals(accountId))).go();
    });
  }

  ServerSource _source(String id, Uri baseUrl, Credentials credentials) =>
      SubsonicSource(
        accountId: id,
        client: SubsonicClient(
          baseUrl: baseUrl,
          credentials: credentials,
          http: _http,
        ),
      );

  static ServerAccount _toAccount(AccountRow row) => ServerAccount(
    id: row.id,
    name: row.name,
    baseUrl: Uri.parse(row.baseUrl),
    userName: row.userName,
    product: row.product,
    lastSyncAt: row.lastSyncAt,
  );

  Future<void> dispose() async {
    await _subscription?.cancel();
    await _changes.close();
  }
}
