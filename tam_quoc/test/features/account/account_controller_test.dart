import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/core/storage/key_value_store.dart';
import 'package:tam_quoc/core/storage/save_document.dart';
import 'package:tam_quoc/core/storage/shared_preferences_store.dart';
import 'package:tam_quoc/features/account/account_controller.dart';
import 'package:tam_quoc/features/account/account_di.dart';
import 'package:tam_quoc/features/account/domain/entities/account_mode.dart';
import 'package:tam_quoc/features/account/domain/entities/save_clash.dart';
import 'package:tam_quoc/features/profile/profile_di.dart';
import 'package:tam_quoc/features/welfare/welfare_di.dart';

import '../../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Kho thật của máy, chỉ thay phần đĩa: ghi ở đây không xong ngay lập tức.
  late KeyValueStore store;
  late DateTime now;
  late ProviderContainer game;

  /// Mở app trên [store]. Bản lưu cũ có người chơi tên "Thử".
  Future<void> open({bool isNewcomer = false}) async {
    rootBundle.clear();
    game = ProviderContainer(
      overrides: [
        ...await testOverrides(store: store, isNewcomer: isNewcomer),
        accountModeProvider.overrideWithValue(AccountMode.test),
        fakeServerDelayProvider.overrideWithValue(Duration.zero),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(game.dispose);
  }

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    store = await SharedPreferencesStore.open();
    now = DateTime(2026, 12, 30, 9);
  });

  AccountController account() => game.read(accountProvider.notifier);
  AccountState state() => game.read(accountProvider);
  String name() => game.read(profileProvider).name;
  int gold() => game.read(walletProvider)[GameResource.gold];
  void rename(String name) => game
      .read(gameSaveProvider.notifier)
      .commit((it) => it.update(profileSlice, (p) => p.copyWith(name: name)));

  Future<void> playAt(String serverId) async {
    account().choose(serverId);
    expect(await account().play(), AccountResult.done);
  }

  test('chưa vào nhân vật nào thì không đụng tới bản lưu nào', () async {
    await open();
    final before = store.read(SaveDocument.mainKey);
    rename('Lạc');
    expect(store.read(SaveDocument.mainKey), before);
  });

  test('bản lưu cũ thành nhân vật ở S1, bản gốc còn nguyên', () async {
    await open();
    final old = store.read(SaveDocument.mainKey);
    expect(state().target.server.id, 's1');
    expect(state().target.character?.name, 'Thử');

    expect(await account().play(), AccountResult.done);
    expect(state().playingId, 's1');
    expect(name(), 'Thử');
    rename('Mới');
    expect(store.read(SaveDocument.mainKey), old);

    // Mở lại app: vào tiếp nhân vật, không chép đè bản cũ lần nữa.
    game.dispose();
    await open();
    await account().play();
    expect(name(), 'Mới');
  });

  test('đã tải danh sách server mà không chọn thì vẫn vào S1', () async {
    await open();
    await account().refresh();
    expect(await account().play(), AccountResult.done);
    expect((state().playingId, name()), ('s1', 'Thử'));
  });

  test('tắt app giữa lúc chép thì lần sau chép lại, không mất gì', () async {
    await open();
    await account().play();
    final device = store.read('account.device')! as String;
    final key = state().device.active!.key;
    game.dispose();
    // Đã có tài khoản nhưng chưa kịp ghi bản lưu và dấu đã chép.
    store
      ..write(
        'account.device',
        device.replaceAll('"adopted":true', '"adopted":false'),
      )
      ..remove('p.$key.s1.${SaveDocument.mainKey}')
      ..remove('p.$key.s1.${SaveDocument.backupKey}')
      ..remove('server.fake');
    await open();
    expect(await account().play(), AccountResult.done);
    expect(name(), 'Thử');
    expect(state().device.active!.key, key);
  });

  test('mỗi server một nhân vật, đổi qua lại không lẫn', () async {
    await open();
    await account().refresh();
    await playAt('s1');
    final goldAtFirst = gold();
    await playAt('s2');
    expect(name(), isEmpty);
    rename('Hai');
    game
        .read(gameSaveProvider.notifier)
        .commit(
          (it) => it.update(
            walletSlice,
            (w) => w + ResourceBag({GameResource.gold: 777}),
          ),
        );
    final goldAtSecond = gold();

    await playAt('s1');
    expect((name(), gold()), ('Thử', goldAtFirst));
    await playAt('s2');
    expect((name(), gold()), ('Hai', goldAtSecond));
    await account().refresh();
    expect(state().entryOf('s1').character?.name, 'Thử');
    expect(state().entryOf('s2').character?.name, 'Hai');
    expect(state().entryOf('s3').character, isNull);
  });

  test('hai người chơi trên một máy không ghi lẫn vào nhau', () async {
    await open();
    await account().play();
    await account().sync();
    final first = state().device.active!;

    account().switchTo(null);
    expect(await account().play(), AccountResult.done);
    expect(name(), isEmpty);
    rename('Khác');
    expect(await account().sync(), AccountResult.done);
    final second = state().device.active!;
    expect(second.user!.publicCode, isNot(first.user!.publicCode));
    expect(second.user!.publicCode, hasLength(8));

    account().switchTo(first);
    await account().play();
    expect(name(), 'Thử');
    expect(state().device.active!.user!.publicCode, first.user!.publicCode);
  });

  test('máy mất bản lưu thì lấy lại từ server', () async {
    await open();
    await account().play();
    rename('Giữ');
    await account().sync();
    final scope = state().device.active!.scopeOf('s1');
    game.dispose();
    store
      ..remove('$scope${SaveDocument.mainKey}')
      ..remove('$scope${SaveDocument.backupKey}');
    await open();
    expect(await account().play(), AccountResult.done);
    expect(name(), 'Giữ');
  });

  group('hai bản tiến độ', () {
    Future<SaveClash> clash() async {
      await open();
      await account().play();
      await account().sync();
      expect(await account().playElsewhere(), AccountResult.done);
      rename('Trên máy');
      expect(await account().sync(), AccountResult.clash);
      return state().clash!;
    }

    int exp() => game.read(profileProvider).exp;

    test('chọn bản trên server, bản trên máy lấy lại được', () async {
      final found = await clash();
      expect(found.local.name, 'Trên máy');
      expect(found.remote.character.name, 'Thử');
      await account().resolveClash(keepsLocal: false);
      expect(state().clash, isNull);
      expect((name(), exp()), ('Thử', 500));

      final kept = account().kept.single;
      expect(kept.character.name, 'Trên máy');
      expect(account().takeBack(kept), AccountResult.done);
      expect((name(), exp()), ('Trên máy', 0));
      expect(account().kept.single.character.name, 'Thử');
      expect(await account().sync(), AccountResult.done);
    });

    test('giờ online đang chạy không ghi đè lên bản vừa tải về', () async {
      await open();
      await account().play();
      game.read(onlineSessionProvider.notifier).start();
      await account().sync();
      await account().playElsewhere();
      now = now.add(const Duration(minutes: 3));
      expect(await account().sync(), AccountResult.done);
      expect(exp(), 500);

      await account().playElsewhere();
      rename('Trên máy');
      now = now.add(const Duration(minutes: 3));
      expect(await account().sync(), AccountResult.clash);
      await account().resolveClash(keepsLocal: false);
      expect((name(), exp()), ('Thử', 1000));
      game.dispose();
      await open();
      await account().play();
      expect((name(), exp()), ('Thử', 1000));
    });

    test('chọn bản trên máy thì server theo máy', () async {
      await clash();
      await account().resolveClash(keepsLocal: true);
      expect((name(), exp()), ('Trên máy', 0));
      expect(account().kept.single.character.name, 'Thử');
      final remote = await game.read(accountApiProvider).pull('s1');
      expect(remote!.character.name, 'Trên máy');
    });

    test('để sau thì lần đồng bộ kế hỏi lại, chưa bản nào bị thay', () async {
      await clash();
      account().dismissClash();
      expect(name(), 'Trên máy');
      expect(await account().sync(), AccountResult.clash);
    });

    test('đang chơi thì không tự thay tiến trình', () async {
      await open();
      await account().play();
      await account().sync();
      await account().playElsewhere();
      expect(await account().sync(canPull: false), AccountResult.done);
      expect(exp(), 0);
      expect(await account().sync(), AccountResult.done);
      expect(exp(), 500);
    });

    test('bản đã cất hết hạn sau 30 ngày', () async {
      await clash();
      await account().resolveClash(keepsLocal: false);
      now = now.add(const Duration(days: 29));
      expect(account().kept, hasLength(1));
      now = now.add(const Duration(days: 1));
      expect(account().kept, isEmpty);
    });
  });

  group('server hỏng', () {
    test('lần đầu mở mà mất mạng vẫn chơi được, có mạng thì đăng ký', () async {
      await open(isNewcomer: true);
      game.read(fakeAccountApiProvider).isOffline = true;
      expect(await account().play(), AccountResult.alone);
      rename('Ngoại tuyến');
      expect(await account().sync(), AccountResult.offline);
      expect(state().device.active!.user, isNull);

      game.read(fakeAccountApiProvider).isOffline = false;
      expect(await account().sync(), AccountResult.done);
      expect(state().device.active!.user, isNotNull);
      expect(name(), 'Ngoại tuyến');
    });

    test('mất mạng thì không vào server chưa có nhân vật trên máy', () async {
      await open();
      await account().refresh();
      await playAt('s1');
      game.read(fakeAccountApiProvider).isOffline = true;
      account().choose('s2');
      expect(await account().play(), AccountResult.offline);
      // Vẫn đang chơi nhân vật cũ.
      expect((state().playingId, name()), ('s1', 'Thử'));
    });

    test('bảo trì: không tạo nhân vật mới, nhân vật cũ vẫn chơi', () async {
      await open();
      await account().refresh();
      account().choose('s4');
      expect(await account().play(), AccountResult.maintenance);
      expect(state().playingId, isNull);

      await playAt('s1');
      game.read(fakeAccountApiProvider).setDown('s1', isDown: true);
      expect(await account().sync(), AccountResult.maintenance);
      expect(await account().play(), AccountResult.alone);
    });

    test('hết phiên thì tự đăng nhập lại đúng tài khoản', () async {
      await open();
      await account().play();
      final code = state().device.active!.user!.publicCode;
      game.read(fakeAccountApiProvider).expireSession();
      rename('Sau');
      expect(await account().sync(), AccountResult.done);
      expect(state().device.active!.user!.publicCode, code);
    });
  });

  test('đăng xuất rồi vào lại đúng nhân vật', () async {
    await open();
    await account().play();
    rename('Còn');
    final code = state().device.active!.user!.publicCode;
    await account().signOut();
    expect((state().playingId, state().device.active), (null, null));
    expect(name(), isEmpty);
    expect(state().target.character?.name, 'Còn');

    await account().play();
    expect(name(), 'Còn');
    expect(state().device.active!.user!.publicCode, code);
  });

  test('xóa tài khoản: mất ở máy và server, bản cũ không quay lại', () async {
    await open();
    await account().refresh();
    await playAt('s1');
    await playAt('s2');
    rename('Hai');
    await account().sync();
    final key = state().device.active!.key;

    game.read(fakeAccountApiProvider).isOffline = true;
    expect(await account().deleteAccount(), AccountResult.offline);
    expect((state().playingId, name()), ('s2', 'Hai'));

    game.read(fakeAccountApiProvider).isOffline = false;
    expect(await account().deleteAccount(), AccountResult.done);
    expect(state().playingId, isNull);
    expect(state().entries.every((it) => it.character == null), isTrue);
    for (final server in ['s1', 's2']) {
      expect(store.read('p.$key.$server.${SaveDocument.mainKey}'), isNull);
    }
    expect(store.read('server.fake')! as String, isNot(contains('Hai')));

    await account().play();
    expect(name(), isEmpty);
  });
}
