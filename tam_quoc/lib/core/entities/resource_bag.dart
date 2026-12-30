import 'game_resource.dart';

/// Một nhóm tài nguyên bất biến: số dư của người chơi, một phần thưởng hoặc
/// một mức giá. Không bao giờ chứa số âm.
class ResourceBag {
  /// Loại có số lượng 0 được bỏ qua, số âm là lỗi lập trình.
  factory ResourceBag([
    Map<GameResource, int> amounts = const {},
    int paidJade = 0,
  ]) {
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
    }, paidJade.clamp(0, amounts[GameResource.jade] ?? 0));
  }

  const ResourceBag._(this._amounts, this.paidJade);

  static const empty = ResourceBag._({}, 0);

  final Map<GameResource, int> _amounts;

  /// Phần ngọc có được do mua, nằm trong tổng số ngọc. Phần còn lại là ngọc
  /// tặng.
  final int paidJade;

  int operator [](GameResource resource) => _amounts[resource] ?? 0;

  bool get isEmpty => _amounts.isEmpty;

  /// Các loại có số lượng lớn hơn 0, luôn theo thứ tự của [GameResource].
  Iterable<MapEntry<GameResource, int>> get entries => _amounts.entries;

  ResourceBag operator +(ResourceBag other) => _combine(
    other,
    (mine, theirs) => mine + theirs,
    paidJade: paidJade + other.paidJade,
  );

  /// Cùng số ngọc nhưng tính là ngọc mua.
  ResourceBag get asPaid => ResourceBag(_amounts, this[GameResource.jade]);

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
    // Tiêu ngọc tặng trước: số ngọc mua chỉ giảm khi tổng tụt xuống dưới nó.
    return _combine(cost, (mine, price) => mine - price, paidJade: paidJade);
  }

  /// Lấy lại [gift] đã cho nhầm hoặc cho thử; phần đã tiêu thì thôi.
  ResourceBag takeBack(ResourceBag gift) => _combine(
    gift,
    (mine, given) => mine > given ? mine - given : 0,
    paidJade: paidJade > gift.paidJade ? paidJade - gift.paidJade : 0,
  );

  ResourceBag _combine(
    ResourceBag other,
    int Function(int, int) merge, {
    int paidJade = 0,
  }) => ResourceBag({
    for (final resource in GameResource.values)
      resource: merge(this[resource], other[resource]),
  }, paidJade);

  Map<String, Object?> toJson() => {
    for (final entry in entries) entry.key.name: entry.value,
    if (paidJade > 0) _paidKey: paidJade,
  };

  static const _paidKey = 'paidJade';

  /// Bỏ qua loại lạ hoặc số hỏng, để một chỗ sai không làm mất cả số dư.
  static ResourceBag fromJson(Map<String, Object?> json) => ResourceBag({
    for (final resource in GameResource.values)
      if (json[resource.name] case final int amount when amount > 0)
        resource: amount,
  }, json[_paidKey] is int ? json[_paidKey]! as int : 0);

  @override
  bool operator ==(Object other) =>
      other is ResourceBag &&
      other.paidJade == paidJade &&
      GameResource.values.every(
        (resource) => this[resource] == other[resource],
      );

  @override
  int get hashCode => Object.hashAll([
    for (final resource in GameResource.values) this[resource],
    paidJade,
  ]);

  @override
  String toString() => 'ResourceBag(${toJson()})';
}
