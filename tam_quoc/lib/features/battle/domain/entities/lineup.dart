import '../../../../core/entities/formation_shape.dart';
import '../../../../core/entities/hero_traits.dart';
import 'hero_profile.dart';

export '../../../../core/entities/formation_shape.dart';

/// Ai đứng ô nào. Bất biến; mỗi tướng chỉ có mặt một lần.
class Lineup {
  const Lineup({this.shape = FormationShape.thunder, this.slots = const {}});

  static const maxHeroes = 5;

  final FormationShape shape;

  /// Mã tướng theo ô 1-9.
  final Map<int, String> slots;

  bool get isEmpty => slots.isEmpty;
  bool get isFull => slots.length >= maxHeroes;
  bool contains(String heroId) => slots.containsValue(heroId);

  int? slotOf(String heroId) =>
      slots.entries.where((e) => e.value == heroId).firstOrNull?.key;

  /// Ô trống hợp nhất với vai của tướng: Thủ đứng trước, Công giữa, còn lại sau.
  int? freeSlotFor(HeroRole role) {
    final free = shape.slots.where((slot) => !slots.containsKey(slot)).toList();
    if (free.isEmpty) return null;
    final order = _rowsFor(role);
    free.sort((a, b) {
      final byRow = order.indexOf(_row(a)).compareTo(order.indexOf(_row(b)));
      return byRow != 0 ? byRow : a.compareTo(b);
    });
    return free.first;
  }

  /// Đặt tướng vào ô. Tướng đang đứng ô khác thì hai ô đổi chỗ cho nhau.
  Lineup place(String heroId, int slot) {
    if (!shape.slots.contains(slot)) return this;
    final next = {...slots};
    final from = slotOf(heroId);
    final other = next[slot];
    if (from != null) next.remove(from);
    if (from != null && other != null) next[from] = other;
    next[slot] = heroId;
    return Lineup(shape: shape, slots: next);
  }

  Lineup remove(String heroId) => Lineup(
    shape: shape,
    slots: {
      for (final MapEntry(:key, :value) in slots.entries)
        if (value != heroId) key: value,
    },
  );

  /// Đổi trận hình, giữ thứ tự từ trước ra sau của đội.
  Lineup withShape(FormationShape next) {
    final order = slots.keys.toList()..sort();
    return Lineup(
      shape: next,
      slots: {
        for (final (index, slot) in order.indexed)
          next.slots[index]: slots[slot]!,
      },
    );
  }

  /// Đội mới gồm năm tướng đầu của [ranked], xếp ô theo vai.
  Lineup fill(Iterable<HeroProfile> ranked) {
    final team = ranked.take(maxHeroes).toList()
      ..sort((a, b) => _place(a.role).compareTo(_place(b.role)));
    var lineup = Lineup(shape: shape);
    for (final hero in team) {
      lineup = lineup.place(hero.id, lineup.freeSlotFor(hero.role)!);
    }
    return lineup;
  }

  static int _place(HeroRole role) => switch (role) {
    HeroRole.guardian => 0,
    HeroRole.attacker => 1,
    HeroRole.strategist => 2,
    HeroRole.support => 3,
  };

  static List<int> _rowsFor(HeroRole role) => switch (role) {
    HeroRole.guardian => const [0, 1, 2],
    HeroRole.attacker => const [1, 0, 2],
    HeroRole.strategist || HeroRole.support => const [2, 1, 0],
  };

  static int _row(int slot) => (slot - 1) ~/ 3;
}

/// Tên enum được ghi vào file lưu.
enum LineupKind { campaign, arena, trial, pass }

/// Các đội đã lưu.
class Lineups {
  const Lineups([this._lineups = const {}]);

  final Map<LineupKind, Lineup> _lineups;

  /// Đội Thí Luyện và Vượt Quan chưa xếp lần nào thì dùng đội Chinh Chiến.
  Lineup of(LineupKind kind) =>
      _lineups[kind] ??
      (kind == LineupKind.arena ? null : _lineups[LineupKind.campaign]) ??
      const Lineup();

  bool isSaved(LineupKind kind) => _lineups.containsKey(kind);

  Lineups withLineup(LineupKind kind, Lineup lineup) =>
      Lineups({..._lineups, kind: lineup});
}
