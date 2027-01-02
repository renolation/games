import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/storage/save_document.dart';
import '../../core/utils/uuid.dart';
import 'data/fake_account_api.dart';
import 'data/http_account_api.dart';
import 'domain/entities/account_mode.dart';
import 'domain/entities/character.dart';
import 'domain/services/account_api.dart';

/// Địa chỉ server thật khi dựng: `--dart-define=API_URL=https://…`. Không đặt
/// thì game không gọi mạng nào cho tài khoản.
final apiUrlProvider = Provider<Uri?>(
  (ref) => apiUrlFor(
    const String.fromEnvironment('API_URL'),
    isRelease: kReleaseMode,
  ),
);

/// Bật tài khoản và server giả khi dựng: `--dart-define=TEST_SERVER=true`.
final accountModeProvider = Provider<AccountMode>(
  (ref) => accountModeFor(
    testFlag: const bool.fromEnvironment('TEST_SERVER'),
    isRelease: kReleaseMode,
    apiUrl: ref.watch(apiUrlProvider),
  ),
);

final hasAccountsProvider = Provider<bool>(
  (ref) => ref.watch(accountModeProvider) != AccountMode.off,
);

final fakeServerDelayProvider = Provider<Duration>(
  (ref) => const Duration(milliseconds: 250),
);

final fakeAccountApiProvider = Provider<FakeAccountApi>(
  (ref) => FakeAccountApi(
    ref.watch(keyValueStoreProvider),
    now: ref.watch(clockProvider),
    newId: newUuid,
    delay: ref.watch(fakeServerDelayProvider),
  ),
);

final accountApiProvider = Provider<AccountApi>((ref) {
  final url = ref.watch(apiUrlProvider);
  if (url == null) return ref.watch(fakeAccountApiProvider);
  final api = HttpAccountApi(url);
  ref.onDispose(api.close);
  return api;
});

/// Đọc vài con số của một bản lưu. App nối với các feature giữ những số đó.
final characterReaderProvider =
    Provider<Character Function(SaveDocument save, DateTime playedAt)>(
      (ref) => throw StateError('characterReaderProvider must be overridden'),
    );

/// Mở ngăn của một nhân vật, null là rời nhân vật. App nối với các feature khác
/// để không còn sót gì của nhân vật trước.
final scopeOpenerProvider = Provider<void Function(String? scope)>(
  (ref) => throw StateError('scopeOpenerProvider must be overridden'),
);
