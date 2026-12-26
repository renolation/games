import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/dailies/domain/ad_chest.dart';

void main() {
  const cooldown = Duration(hours: 3);
  final now = DateTime(2026, 12, 26, 12);

  test('chưa mở lần nào thì sẵn sàng ngay', () {
    const chest = AdChest();
    expect(chest.isReady(now, cooldown), isTrue);
    expect(chest.remaining(now, cooldown), Duration.zero);
  });

  test('trong thời gian hồi thì chưa sẵn sàng', () {
    final chest = AdChest(lastOpened: now);
    final later = now.add(const Duration(hours: 1));
    expect(chest.isReady(later, cooldown), isFalse);
    expect(chest.remaining(later, cooldown), const Duration(hours: 2));
  });

  test('đủ thời gian hồi thì sẵn sàng lại', () {
    final chest = AdChest(lastOpened: now);
    final later = now.add(const Duration(hours: 3));
    expect(chest.isReady(later, cooldown), isTrue);
    expect(chest.remaining(later, cooldown), Duration.zero);
  });

  test('opened đặt lại mốc thời gian', () {
    const chest = AdChest();
    final opened = chest.opened(now);
    expect(opened.lastOpened, now);
    expect(opened.isReady(now, cooldown), isFalse);
  });
}
