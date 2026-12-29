import '../../../../core/random/game_random.dart';
import '../entities/pass_buff.dart';

/// Rút các bùa để chọn: không trùng nhau, bỏ bùa đã tới cấp cao nhất.
abstract final class BuffDrawer {
  static const choices = 3;

  static List<String> draw(
    Iterable<PassBuff> all,
    Map<String, int> owned, {
    required List<int> odds,
    required GameRandom random,
    Set<String> except = const {},
  }) {
    final pool = [
      for (final buff in all)
        if ((owned[buff.id] ?? 0) < PassBuff.maxLevel &&
            !except.contains(buff.id))
          buff,
    ];
    final picked = <String>[];
    while (picked.length < choices && pool.isNotEmpty) {
      final tier = _tier(odds, random);
      // Hết bùa ở bậc rút được thì lấy bậc nào còn.
      final same = [
        for (final buff in pool)
          if (buff.tier == tier) buff,
      ];
      final from = same.isEmpty ? pool : same;
      final buff = from[random.nextInt(from.length)];
      picked.add(buff.id);
      pool.remove(buff);
    }
    return picked;
  }

  static BuffTier _tier(List<int> odds, GameRandom random) {
    var roll = random.nextInt(odds.fold(0, (sum, it) => sum + it));
    for (final (index, chance) in odds.indexed) {
      if (roll < chance) return BuffTier.values[index];
      roll -= chance;
    }
    return BuffTier.common;
  }
}
