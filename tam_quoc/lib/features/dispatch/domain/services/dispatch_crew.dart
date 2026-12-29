import '../../../../core/entities/hero_traits.dart';
import '../../../battle/domain/entities/hero_profile.dart';
import '../entities/dispatch_rules.dart';

/// Ai đi được việc nào.
abstract final class DispatchCrew {
  static bool fits(DispatchJob job, List<HeroProfile> crew) =>
      crew.length == job.heroCount &&
      job.roles.every((role) => crew.any((it) => it.role == role)) &&
      (job.faction == null || crew.any((it) => it.faction == job.faction));

  /// Cả nhóm cùng phe. Đi một mình thì không tính.
  static bool isUnited(List<HeroProfile> crew) =>
      crew.length > 1 && crew.every((it) => it.faction == crew.first.faction);

  /// Nhóm đi được [job], ưu tiên cùng phe để được thêm quà rồi tới thứ tự của
  /// [free]. Null khi không đủ người.
  static List<HeroProfile>? pick(DispatchJob job, List<HeroProfile> free) {
    for (final faction in Faction.values) {
      if (job.faction != null && job.faction != faction) continue;
      final crew = _fill(job, [
        for (final hero in free)
          if (hero.faction == faction) hero,
      ]);
      if (crew != null) return crew;
    }
    return _fill(job, free);
  }

  static List<HeroProfile>? _fill(DispatchJob job, List<HeroProfile> free) {
    final crew = <HeroProfile>[];
    for (final role in job.roles) {
      final able = free.where((it) => it.role == role);
      // Người đúng phe lo luôn yêu cầu phe, khỏi tốn thêm một chỗ.
      final hero =
          able.where((it) => it.faction == job.faction).firstOrNull ??
          able.firstOrNull;
      if (hero == null) return null;
      crew.add(hero);
    }
    if (job.faction != null && !crew.any((it) => it.faction == job.faction)) {
      final hero = free
          .where((it) => it.faction == job.faction && !crew.contains(it))
          .firstOrNull;
      if (hero == null) return null;
      crew.add(hero);
    }
    if (crew.length > job.heroCount) return null;
    crew.addAll(
      free
          .where((it) => !crew.contains(it))
          .take(job.heroCount - crew.length)
          .toList(),
    );
    return fits(job, crew) ? crew : null;
  }
}
