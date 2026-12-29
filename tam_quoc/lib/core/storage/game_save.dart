import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core_di.dart';
import 'save_document.dart';

/// Cách một feature đọc và ghi phần của mình trong file lưu. [decode] nhận map
/// rỗng khi chưa có gì, và không bao giờ ném lỗi vì dữ liệu hỏng.
class SaveSlice<T extends Object> {
  const SaveSlice(this.name, {required this.decode, required this.encode});

  final String name;
  final T Function(Map<String, Object?> json) decode;
  final Map<String, Object?> Function(T value) encode;
}

/// Toàn bộ tiến trình tại một thời điểm, bất biến.
class SaveSnapshot {
  SaveSnapshot(this._document, [Map<String, Object> values = const {}])
    : _values = {...values};

  final SaveDocument _document;
  final Map<String, Object> _values;

  T read<T extends Object>(SaveSlice<T> slice) =>
      (_values[slice.name] ??= slice.decode(_document.section(slice.name)))
          as T;
}

/// Bản nháp của một lần ghi. Mọi thay đổi trong cùng một [GameSave.commit] được
/// lưu chung, nên không bao giờ có chuyện trừ vàng mà chưa lên cấp.
class SaveDraft {
  SaveDraft(this._base);

  final SaveSnapshot _base;
  final _changes = <String, (Object, Map<String, Object?>)>{};

  T read<T extends Object>(SaveSlice<T> slice) =>
      (_changes[slice.name]?.$1 as T?) ?? _base.read(slice);

  void write<T extends Object>(SaveSlice<T> slice, T value) =>
      _changes[slice.name] = (value, slice.encode(value));

  void update<T extends Object>(
    SaveSlice<T> slice,
    T Function(T value) change,
  ) => write(slice, change(read(slice)));
}

/// Nơi duy nhất thay đổi tiến trình của người chơi.
class GameSave extends Notifier<SaveSnapshot> {
  @override
  SaveSnapshot build() => SaveSnapshot(ref.watch(saveDocumentProvider));

  /// Lỗi ném ra trong [change] thì không có gì được ghi.
  R commit<R>(R Function(SaveDraft draft) change) {
    final draft = SaveDraft(state);
    final result = change(draft);
    if (draft._changes.isEmpty) return result;
    final document = ref.read(saveDocumentProvider);
    document.write({
      for (final MapEntry(:key, :value) in draft._changes.entries)
        key: value.$2,
    });
    state = SaveSnapshot(document, {
      ...state._values,
      for (final MapEntry(:key, :value) in draft._changes.entries)
        key: value.$1,
    });
    return result;
  }

  /// Thay hết tiến trình, dùng khi khôi phục hoặc chơi lại từ đầu.
  void replaceAll(Map<String, Map<String, Object?>> sections) {
    final document = ref.read(saveDocumentProvider)..replaceAll(sections);
    state = SaveSnapshot(document);
  }
}
