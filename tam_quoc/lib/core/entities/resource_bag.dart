import 'game_resource.dart';

/// Một nhóm tài nguyên bất biến: số dư của người chơi, một phần thưởng hoặc
/// một mức giá. Không bao giờ chứa số âm.
class ResourceBag {
  /// Loại có số lượng 0 được bỏ qua, số âm là lỗi lập trình.
  factory ResourceBag([Map<GameResource, int> amounts = const {}]) {
    for (final MapEntry(key: resource, value: amount) in amounts.entries) {
      if (amount < 0) {
        throw ArgumentError.value(
          amount,
          resource.name,
          'Must not be negative',
        );
      }
    }
    return ResourceBag._({
      for (final resource in GameResource.values)
        if ((amounts[resource] ?? 0) > 0) resource: amounts[resource]!,
    });
  }

  const ResourceBag._(this._amounts);

  static const empty = ResourceBag._({});

  final Map<GameResource, int> _amounts;

  int operator [](GameResource resource) => _amounts[resource] ?? 0;

  bool get isEmpty => _amounts.isEmpty;

  /// Các loại có số lượng lớn hơn 0, luôn theo thứ tự của [GameResource].
  Iterable<MapEntry<GameResource, int>> get entries => _amounts.entries;

  ResourceBag operator +(ResourceBag other) =>
      _combine(other, (mine, theirs) => mine + theirs);

  bool covers(ResourceBag cost) =>
      cost.entries.every((entry) => this[entry.key] >= entry.value);

  /// Phần còn thiếu để trả [cost]; rỗng khi đủ.
  ResourceBag missingFor(ResourceBag cost) => cost._combine(
    this,
    (needed, owned) => needed > owned ? needed - owned : 0,
  );

  /// Trừ [cost]. Nơi gọi phải kiểm tra [covers] trước.
  ResourceBag spend(ResourceBag cost) {
    if (!covers(cost)) {
      throw StateError('Not enough resources: missing ${missingFor(cost)}');
    }
    return _combine(cost, (mine, price) => mine - price);
  }

  ResourceBag _combine(ResourceBag other, int Function(int, int) merge) =>
      ResourceBag({
        for (final resource in GameResource.values)
          resource: merge(this[resource], other[resource]),
      });

  Map<String, Object?> toJson() => {
    for (final entry in entries) entry.key.name: entry.value,
  };

  /// Bỏ qua loại lạ hoặc số hỏng, để một chỗ sai không làm mất cả số dư.
  static ResourceBag fromJson(Map<String, Object?> json) => ResourceBag({
    for (final resource in GameResource.values)
      if (json[resource.name] case final int amount when amount > 0)
        resource: amount,
  });

  @override
  bool operator ==(Object other) =>
      other is ResourceBag &&
      GameResource.values.every(
        (resource) => this[resource] == other[resource],
      );

  @override
  int get hashCode => Object.hashAll([
    for (final resource in GameResource.values) this[resource],
  ]);

  @override
  String toString() => 'ResourceBag(${toJson()})';
}
