import 'key_value_store.dart';

/// Một ngăn riêng trong [KeyValueStore], để mỗi nhân vật có bản lưu của mình.
class PrefixedStore implements KeyValueStore {
  const PrefixedStore(this._store, this.prefix);

  final KeyValueStore _store;
  final String prefix;

  @override
  Object? read(String key) => _store.read('$prefix$key');

  @override
  void write(String key, Object value) => _store.write('$prefix$key', value);

  @override
  void remove(String key) => _store.remove('$prefix$key');

  @override
  Future<void> flush() => _store.flush();
}
