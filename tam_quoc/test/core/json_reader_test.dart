import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/entities/hero_traits.dart';
import 'package:tam_quoc/core/utils/json_reader.dart';

void main() {
  const json = <String, Object?>{
    'level': 12,
    'name': 'Minh Chủ',
    'music': false,
    'faction': 'shu',
    'team': ['a', 3, 'b'],
    'bag': <String, Object?>{'x': 1},
  };

  test('đọc đúng kiểu', () {
    expect(json.readInt('level'), 12);
    expect(json.readString('name'), 'Minh Chủ');
    expect(json.readBool('music', fallback: true), isFalse);
    expect(json.readEnum('faction', Faction.values), Faction.shu);
    expect(json.readList<String>('team'), ['a', 'b']);
    expect(json.readObject('bag'), {'x': 1});
  });

  test('thiếu, sai kiểu hoặc ngoài khoảng thì dùng mặc định', () {
    expect(json.readInt('name', fallback: 1), 1);
    expect(json.readInt('level', fallback: 1, max: 10), 1);
    expect(json.readInt('level', fallback: 20, min: 20), 20);
    expect(json.readString('level'), isNull);
    expect(json.readBool('none', fallback: true), isTrue);
    expect(json.readEnum('name', Faction.values), isNull);
    expect(json.readList<int>('name'), isEmpty);
    expect(json.readObject('level'), isEmpty);
  });
}
