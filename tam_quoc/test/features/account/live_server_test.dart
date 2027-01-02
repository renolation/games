import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/storage/key_value_store.dart';
import 'package:tam_quoc/features/account/account_controller.dart';
import 'package:tam_quoc/features/account/account_di.dart';
import 'package:tam_quoc/features/account/data/account_codecs.dart';
import 'package:tam_quoc/features/account/domain/entities/account_mode.dart';
import 'package:tam_quoc/features/account/domain/entities/device_accounts.dart';
import 'package:tam_quoc/features/profile/profile_di.dart';

import '../../support/fakes.dart';

const _url = String.fromEnvironment('API_URL');

/// Chạy với server thật trên máy:
/// `flutter test --dart-define=API_URL=http://127.0.0.1:3000 <file này>`.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // Flutter chặn mạng trong test, riêng file này cần.
  HttpOverrides.global = null;

  Future<ProviderContainer> device(KeyValueStore store) async {
    rootBundle.clear();
    final game = ProviderContainer(
      overrides: await testOverrides(store: store, isNewcomer: true),
    );
    addTearDown(game.dispose);
    return game;
  }

  AccountController account(ProviderContainer game) =>
      game.read(accountProvider.notifier);
  String name(ProviderContainer game) => game.read(profileProvider).name;
  void rename(ProviderContainer game, String name) => game
      .read(gameSaveProvider.notifier)
      .commit((it) => it.update(profileSlice, (p) => p.copyWith(name: name)));

  test('hai máy cùng tài khoản đồng bộ, xung đột rồi xóa', () async {
    final first = await device(MemoryStore());
    expect(first.read(accountModeProvider), AccountMode.live);
    await account(first).refresh();
    expect(first.read(accountProvider).entries.length, greaterThan(1));
    account(first).choose('s1');
    expect(await account(first).play(), AccountResult.done);
    rename(first, 'Máy Một');
    expect(await account(first).sync(), AccountResult.done);
    expect(account(first).lastSync?.revision, 1);

    // Máy thứ hai chỉ biết chìa khóa của tài khoản.
    final local = first.read(accountProvider).device.active!;
    final otherStore = MemoryStore()
      ..write(
        'account.device',
        encodeDevice(
          const DeviceAccounts()
              .use(LocalAccount(key: 'may2', secret: local.secret))
              .adopted(),
        ),
      );
    final second = await device(otherStore);
    await account(second).refresh();
    expect(await account(second).play(), AccountResult.done);
    expect(name(second), name(first));
    expect(
      second.read(accountProvider).account?.user?.id,
      first.read(accountProvider).account?.user?.id,
    );

    rename(second, 'Máy Hai');
    expect(await account(second).sync(), AccountResult.done);
    rename(first, 'Máy Một Mới');
    expect(await account(first).sync(), AccountResult.clash);
    expect(first.read(accountProvider).clash?.remote.character.name, 'Máy Hai');
    expect(
      await account(first).resolveClash(keepsLocal: false),
      AccountResult.done,
    );
    expect(name(first), 'Máy Hai');
    expect(account(first).kept.single.character.name, 'Máy Một Mới');

    // S4 đang bảo trì trong dữ liệu thử.
    account(first).choose('s4');
    expect(await account(first).play(), AccountResult.maintenance);

    expect(await account(first).deleteAccount(), AccountResult.done);
    // Máy kia giữ token cũ: tự đăng nhập lại thành người mới và vẫn còn bản lưu
    // của mình.
    expect(await account(second).sync(), AccountResult.done);
    expect(name(second), 'Máy Hai');
    expect(await account(second).deleteAccount(), AccountResult.done);
  }, skip: _url.isEmpty ? 'cần API_URL và server đang chạy' : false);
}
