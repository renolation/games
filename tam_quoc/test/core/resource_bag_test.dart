import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';

void main() {
  final purse = ResourceBag({GameResource.gold: 500, GameResource.jade: 10});

  test('cộng hai nhóm tài nguyên', () {
    final sum =
        purse + ResourceBag({GameResource.gold: 1, GameResource.exp: 2});
    expect(sum[GameResource.gold], 501);
    expect(sum[GameResource.jade], 10);
    expect(sum[GameResource.exp], 2);
    expect(purse[GameResource.gold], 500, reason: 'bản cũ không đổi');
  });

  test('trả vừa đủ thì hết sạch loại đó', () {
    final cost = ResourceBag({GameResource.gold: 500});
    expect(purse.covers(cost), isTrue);
    expect(purse.spend(cost), ResourceBag({GameResource.jade: 10}));
  });

  test('thiếu thì cho biết thiếu gì và không trừ được', () {
    final cost = ResourceBag({GameResource.gold: 501, GameResource.ember: 3});
    expect(purse.covers(cost), isFalse);
    expect(
      purse.missingFor(cost),
      ResourceBag({GameResource.gold: 1, GameResource.ember: 3}),
    );
    expect(() => purse.spend(cost), throwsStateError);
  });

  test('không nhận số âm', () {
    expect(() => ResourceBag({GameResource.gold: -1}), throwsArgumentError);
  });

  test('số 0 coi như không có', () {
    expect(ResourceBag({GameResource.gold: 0}), ResourceBag.empty);
    expect(ResourceBag({GameResource.gold: 0}).isEmpty, isTrue);
  });

  test('ghi ra JSON rồi đọc lại vẫn như cũ', () {
    expect(ResourceBag.fromJson(purse.toJson()), purse);
    expect(ResourceBag.fromJson(purse.toJson()).hashCode, purse.hashCode);
  });

  test('một trường hỏng không làm mất phần còn lại', () {
    expect(
      ResourceBag.fromJson({'gold': 'x', 'jade': 5, 'exp': -4, 'lạ': 1}),
      ResourceBag({GameResource.jade: 5}),
    );
  });
}
