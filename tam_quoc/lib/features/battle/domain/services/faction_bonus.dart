import '../../../../core/entities/hero_traits.dart';

/// Phe đông nhất trong đội và số tướng của phe đó; null khi đội trống.
(Faction, int)? largestFaction(Iterable<Faction> team) {
  final counts = <Faction, int>{};
  for (final faction in team) {
    counts.update(faction, (count) => count + 1, ifAbsent: () => 1);
  }
  if (counts.isEmpty) return null;
  final top = counts.entries.reduce((a, b) => b.value > a.value ? b : a);
  return (top.key, top.value);
}
