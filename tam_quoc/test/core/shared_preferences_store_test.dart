import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tam_quoc/core/storage/key_value_store.dart';
import 'package:tam_quoc/core/storage/shared_preferences_store.dart';

void main() {
  test('ghi, xóa rồi mở lại từ đĩa', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final store = await SharedPreferencesStore.open()
      ..write('text', 'cũ')
      ..write('text', 'mới')
      ..write('number', 3)
      ..write('flag', true)
      ..write('gone', 1)
      ..remove('gone');
    await store.flush();

    final reopened = await SharedPreferencesStore.open();
    expect(reopened.read('text'), 'mới');
    expect(reopened.read('number'), 3);
    expect(reopened.read('flag'), true);
    expect(reopened.read('gone'), isNull);
  });

  test('vừa ghi hay xóa là đọc thấy ngay, chưa cần đợi ghi xong', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final store = await SharedPreferencesStore.open()
      ..write('key', 1);
    expect(store.read('key'), 1);
    store.write('key', 2);
    expect(store.read('key'), 2);
    await store.flush();
    expect(store.read('key'), 2);
    store.remove('key');
    expect(store.read('key'), isNull);
    await store.flush();
    expect(store.read('key'), isNull);
  });

  test('kiểu không hỗ trợ thì bỏ qua, các lần ghi sau vẫn chạy', () async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    final store = await SharedPreferencesStore.open()
      ..write('bad', 1.5)
      ..write('good', 2);
    await store.flush();
    expect((await SharedPreferencesStore.open()).read('good'), 2);
  });

  test('không mở được kho thì chạy tạm trong bộ nhớ', () async {
    SharedPreferencesAsyncPlatform.instance = null;
    expect(await SharedPreferencesStore.open(), isA<MemoryStore>());
  });
}
