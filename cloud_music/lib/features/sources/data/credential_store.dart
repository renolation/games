import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/entities/credentials.dart';

/// Mật khẩu và API key, chỉ nằm trong kho bảo mật của hệ điều hành.
abstract interface class CredentialStore {
  Future<Credentials?> read(String accountId);
  Future<void> write(String accountId, Credentials credentials);
  Future<void> delete(String accountId);
}

class SecureCredentialStore implements CredentialStore {
  const SecureCredentialStore();

  static const _storage = FlutterSecureStorage(
    // Phát nền khi khóa màn hình vẫn cần đọc được sau lần mở khóa đầu tiên.
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  static String _key(String accountId) => 'account.$accountId';

  @override
  Future<Credentials?> read(String accountId) async {
    final text = await _storage.read(key: _key(accountId));
    if (text == null) return null;
    return switch (jsonDecode(text)) {
      {'user': final String user, 'password': final String password} =>
        PasswordCredentials(userName: user, password: password),
      {'apiKey': final String key} => ApiKeyCredentials(key),
      _ => null,
    };
  }

  @override
  Future<void> write(String accountId, Credentials credentials) =>
      _storage.write(
        key: _key(accountId),
        value: jsonEncode(switch (credentials) {
          PasswordCredentials(:final userName, :final password) => {
            'user': userName,
            'password': password,
          },
          ApiKeyCredentials(:final apiKey) => {'apiKey': apiKey},
        }),
      );

  @override
  Future<void> delete(String accountId) =>
      _storage.delete(key: _key(accountId));
}
