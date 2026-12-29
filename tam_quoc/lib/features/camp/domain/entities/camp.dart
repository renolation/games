import '../../../../core/entities/game_resource.dart';
import '../../../../core/entities/resource_bag.dart';
import '../../../../core/time/elapsed.dart';

/// Các công trình. Tên enum được ghi vào file lưu nên không đổi tên khi đã phát
/// hành.
enum Building { hall, barracks, forge, shop }

/// Công trình đang nâng.
class BuildWork {
  const BuildWork(this.building, {required this.start, required this.time});

  final Building building;
  final DateTime start;
  final Duration time;

  /// Giờ máy bị chỉnh lùi thì coi như mới bắt đầu, không phải đợi lâu hơn.
  Duration left(DateTime now) =>
      time - elapsedSince(start, now: now, cap: time);
}

/// Điều kiện còn thiếu để nâng một công trình.
sealed class BuildNeed {
  const BuildNeed({required this.isMet});

  final bool isMet;
}

class StageNeed extends BuildNeed {
  const StageNeed(this.stage, {required super.isMet});

  final int stage;
}

class BuildingNeed extends BuildNeed {
  const BuildingNeed(this.building, this.level, {required super.isMet});

  final Building building;
  final int level;
}

class CampRules {
  const CampRules({
    required this.percentPerLevel,
    required this.gold,
    required this.minutes,
    required this.hallStages,
    required this.forgeLevels,
    required this.discountPerLevel,
  });

  static const maxLevel = 10;

  /// Thu nhập treo máy tăng thêm cho mỗi cấp trên 1.
  final int percentPerLevel;

  /// Giá vàng để nâng từ cấp `i + 1`.
  final Map<Building, List<int>> gold;

  /// Số phút để nâng từ cấp `i + 1`.
  final List<int> minutes;

  /// Ải Thường cần qua để Đại Sảnh lên cấp `i + 2`.
  final List<int> hallStages;

  /// Cấp lò để rèn được từng phẩm, từ thấp tới cao.
  final List<int> forgeLevels;

  /// Phần trăm bớt giá trong Cửa Hàng cho mỗi cấp trên 1.
  final int discountPerLevel;

  double boostAt(int level) => 1 + percentPerLevel * (level - 1) / 100;

  int discountAt(int level) => discountPerLevel * (level - 1);

  ResourceBag costOf(Building building, int level) =>
      ResourceBag({GameResource.gold: gold[building]![level - 1]});

  Duration timeAt(int level) => Duration(minutes: minutes[level - 1]);

  /// Đại Sảnh theo ải và Lò Rèn, các công trình khác theo Đại Sảnh.
  List<BuildNeed> needsFor(Building building, CampState camp, int cleared) {
    final target = camp.levelOf(building) + 1;
    if (target > maxLevel) return const [];
    BuildingNeed need(Building other, int level) =>
        BuildingNeed(other, level, isMet: camp.levelOf(other) >= level);
    if (building != Building.hall) return [need(Building.hall, target)];
    final stage = hallStages[target - 2];
    return [
      StageNeed(stage, isMet: cleared >= stage),
      need(Building.forge, target - 1),
    ];
  }
}

/// Trú Địa của người chơi. Bất biến.
class CampState {
  const CampState({this.levels = const {}, this.work, this.hasBuilt = false});

  /// Đại Sảnh hơn một cấp để ngay lúc mở đã có thứ nâng được.
  static const _startLevels = {Building.hall: 2};

  final Map<Building, int> levels;
  final BuildWork? work;

  /// Đã từng xây. Lượt đầu xong ngay.
  final bool hasBuilt;

  int levelOf(Building building) =>
      levels[building] ?? _startLevels[building] ?? 1;

  /// Trạng thái tại [now]: việc đã đủ giờ thì cấp mới có hiệu lực.
  CampState at(DateTime now) {
    final work = this.work;
    if (work == null) return this;
    if (work.left(now) == Duration.zero) return _finish(work.building);
    if (!now.isBefore(work.start)) return this;
    return CampState(
      levels: levels,
      hasBuilt: hasBuilt,
      work: BuildWork(work.building, start: now, time: work.time),
    );
  }

  /// Bắt đầu nâng. Chỉ gọi khi không có việc nào đang làm.
  CampState build(Building building, CampRules rules, DateTime now) {
    if (!hasBuilt) return _finish(building);
    return CampState(
      levels: levels,
      hasBuilt: true,
      work: BuildWork(
        building,
        start: now,
        time: rules.timeAt(levelOf(building)),
      ),
    );
  }

  CampState _finish(Building building) => CampState(
    levels: {...levels, building: levelOf(building) + 1},
    hasBuilt: true,
  );
}
