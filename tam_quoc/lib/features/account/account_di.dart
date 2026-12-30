import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/storage/save_document.dart';
import '../../core/utils/uuid.dart';
import 'data/fake_account_api.dart';
import 'domain/entities/account_mode.dart';
import 'domain/entities/character.dart';
import 'domain/services/account_api.dart';

/// Bật tài khoản và server giả khi dựng: `--dart-define=TEST_SERVER=true`.
final accountModeProvider = Provider<AccountMode>(
  (ref) => accountModeFor(
    testFlag: const bool.fromEnvironment('TEST_SERVER'),
    isRelease: kReleaseMode,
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

/// Có server thật thì chỉ thay provider này.
final accountApiProvider = Provider<AccountApi>(
  (ref) => ref.watch(fakeAccountApiProvider),
);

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
