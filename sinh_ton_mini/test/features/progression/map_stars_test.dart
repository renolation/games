import 'package:flutter_test/flutter_test.dart';
import 'package:sinh_ton_mini/features/progression/domain/entities/player_progress.dart';

void main() {
  test('sao mới cộng đúng xu, sao đã có không cộng lại', () {
    const start = PlayerProgress(coins: 0);

    // Hạ trùm lần đầu (bit 0): +20 xu.
    final first = start.earnStars(0, 1);
    expect(first.coins, 20);
    expect(first.newStars, 1);
    expect(first.progress.starsMaskOf(0), 1);
    expect(first.progress.coins, 20);

    // Lần sau thêm sao 2 và 3 (bit 1, 2): chỉ cộng 30 + 50, không cộng lại 20.
    final more = first.progress.earnStars(0, 1 | 2 | 4);
    expect(more.coins, 80);
    expect(more.newStars, 2 | 4);
    expect(more.progress.starsMaskOf(0), 7);

    // Không có sao mới: không cộng, trả về chính nó.
    final again = more.progress.earnStars(0, 7);
    expect(again.coins, 0);
    expect(again.newStars, 0);
    expect(identical(again.progress, more.progress), isTrue);
  });

  test('tổng sao cộng trên mọi bản đồ', () {
    var progress = const PlayerProgress();
    progress = progress.earnStars(0, 7).progress; // 3 sao
    progress = progress.earnStars(1, 1 | 2).progress; // 2 sao
    progress = progress.earnStars(4, 1).progress; // 1 sao
    expect(progress.totalStars, 6);
  });

  test('ba sao khác bản đồ tính riêng', () {
    final a = const PlayerProgress().earnStars(2, 5).progress; // bit 0 và 2
    expect(a.starsMaskOf(2), 5);
    expect(a.starsMaskOf(0), 0);
  });
}
