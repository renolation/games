import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/features/battle/data/lineup_codec.dart';
import 'package:tam_quoc/features/battle/domain/entities/lineup.dart';

void main() {
  const team = Lineup(slots: {2: 'a', 5: 'b'});

  test('đặt vào ô có người thì hai tướng đổi chỗ', () {
    final swapped = team.place('a', 5);
    expect(swapped.slots, {2: 'b', 5: 'a'});
  });

  test('tướng ngoài đội thay người đang đứng', () {
    expect(team.place('c', 2).slots, {2: 'c', 5: 'b'});
  });

  test('ô ngoài trận hình thì bỏ qua', () {
    final outside = [
      for (var slot = 1; slot <= 9; slot++)
        if (!team.shape.slots.contains(slot)) slot,
    ].first;
    expect(team.place('a', outside), same(team));
  });

  test('đổi trận hình giữ đủ người, ô nào cũng hợp lệ', () {
    var full = const Lineup();
    for (final (index, slot) in full.shape.slots.indexed) {
      full = full.place('h$index', slot);
    }
    for (final shape in FormationShape.values) {
      final next = full.withShape(shape);
      expect(next.slots.keys.toSet(), shape.slots.toSet());
      expect(next.slots.values.toSet(), full.slots.values.toSet());
    }
  });

  test('lưu rồi đọc lại ra đúng đội; dữ liệu hỏng thì ra đội trống', () {
    final saved = lineupsSlice.encode(
      const Lineups().withLineup(LineupKind.campaign, team),
    );
    final loaded = lineupsSlice.decode(saved).of(LineupKind.campaign);
    expect(loaded.shape, team.shape);
    expect(loaded.slots, team.slots);
    for (final broken in [
      <String, Object?>{},
      {'campaign': 3},
      {
        'campaign': {'shape': 'x', 'slots': 7},
      },
    ]) {
      expect(
        lineupsSlice.decode(broken).of(LineupKind.campaign).isEmpty,
        isTrue,
      );
    }
  });
}
