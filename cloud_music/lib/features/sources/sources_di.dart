import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../downloads/downloads_di.dart';
import '../library/library_di.dart';
import '../playback/playback_di.dart';
import 'domain/entities/server_account.dart';
import 'domain/repositories/account_repository.dart';

final accountRepositoryProvider = Provider<AccountRepository>(
  (ref) => throw StateError('accountRepositoryProvider must be overridden'),
);

final accountsProvider =
    NotifierProvider<AccountsNotifier, List<ServerAccount>>(
      AccountsNotifier.new,
    );

class AccountsNotifier extends Notifier<List<ServerAccount>> {
  @override
  List<ServerAccount> build() {
    final repository = ref.watch(accountRepositoryProvider);
    final subscription = repository.changes.listen((next) => state = next);
    ref.onDispose(subscription.cancel);
    return repository.accounts;
  }

  /// Gỡ server cùng mọi thứ của nó. Dừng nhạc và xóa file trước, vì cả hai
  /// cần dữ liệu trong thư viện.
  Future<void> remove(String accountId) async {
    await ref.read(playbackControllerProvider).removeAccount(accountId);
    await ref.read(downloadRepositoryProvider).removeAccount(accountId);
    await ref.read(accountRepositoryProvider).remove(accountId);
    await ref.read(coverRepositoryProvider).removeAccount(accountId);
    ref.read(librarySyncProvider).forget(accountId);
  }
}
