import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/storage/key_value_store.dart';
import 'package:tam_quoc/core/storage/save_document.dart';

void main() {
  String saved(int version, Map<String, Object?> sections) =>
      jsonEncode({'version': version, 'sections': sections});

  test('máy mới thì mọi phần đều rỗng', () {
    expect(SaveDocument(MemoryStore()).section('heroes'), isEmpty);
  });

  test('tắt mở lại vẫn còn, và ghi một phần không mất phần khác', () {
    final store = MemoryStore();
    SaveDocument(store)
      ..write({
        'wallet': {'gold': 5},
      })
      ..write({
        'heroes': {'level': 2},
      });
    final reopened = SaveDocument(store);
    expect(reopened.section('wallet'), {'gold': 5});
    expect(reopened.section('heroes'), {'level': 2});
  });

  test('sửa map sau khi ghi không làm đổi dữ liệu đã lưu', () {
    final save = SaveDocument(MemoryStore());
    final wallet = <String, Object?>{'gold': 5};
    save.write({'wallet': wallet});
    wallet['gold'] = 999;
    expect(save.section('wallet'), {'gold': 5});
  });

  test('bản chính hỏng thì lấy bản dự phòng và giữ lại bản hỏng', () {
    final store = MemoryStore({
      SaveDocument.mainKey: '{"version":1,"sec',
      SaveDocument.backupKey: saved(1, {
        'wallet': {'gold': 7},
      }),
    });
    expect(SaveDocument(store).section('wallet'), {'gold': 7});
    expect(store.read(SaveDocument.unreadableKey), '{"version":1,"sec');
  });

  test('cả hai bản hỏng thì bắt đầu lại, không văng', () {
    final store = MemoryStore({
      SaveDocument.mainKey: '[]',
      SaveDocument.backupKey: 3,
    });
    expect(SaveDocument(store).section('wallet'), isEmpty);
  });

  test('mở app thành công thì cập nhật bản dự phòng', () {
    final main = saved(1, {
      'wallet': {'gold': 7},
    });
    final store = MemoryStore({SaveDocument.mainKey: main});
    SaveDocument(store);
    expect(store.read(SaveDocument.backupKey), main);
  });

  test('nâng lần lượt qua từng phiên bản', () {
    final store = MemoryStore({
      SaveDocument.mainKey: saved(1, {'steps': <String, Object?>{}}),
    });
    Map<String, Object?> mark(Map<String, Object?> sections, String step) => {
      'steps': {...sections['steps']! as Map<String, Object?>, step: true},
    };
    final save = SaveDocument(
      store,
      version: 3,
      migrations: {
        1: (sections) => mark(sections, 'to2'),
        2: (sections) => mark(sections, 'to3'),
      },
    );
    expect(save.section('steps').keys, ['to2', 'to3']);
  });

  test('bản lưu của app mới hơn được giữ lại chứ không đọc bừa', () {
    final newer = saved(9, {
      'wallet': {'gold': 7},
    });
    final store = MemoryStore({SaveDocument.mainKey: newer});
    expect(SaveDocument(store).section('wallet'), isEmpty);
    expect(store.read(SaveDocument.unreadableKey), newer);
  });

  test('mỗi phiên bản cũ đều có hàm nâng', () {
    for (var from = 1; from < SaveDocument.currentVersion; from++) {
      final store = MemoryStore({SaveDocument.mainKey: saved(from, {})});
      SaveDocument(store);
      expect(store.read(SaveDocument.unreadableKey), isNull);
    }
  });
}
