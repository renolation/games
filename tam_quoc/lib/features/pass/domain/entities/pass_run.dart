import 'dart:math';

import 'pass_buff.dart';
import 'pass_effect.dart';
import 'pass_rules.dart';

/// Một chuyến Vượt Quan đang đi. Bất biến, lưu sau từng chặng.
class PassRun {
  const PassRun({
    required this.period,
    required this.seed,
    required this.power,
    required this.level,
    required this.guestId,
    required this.previousBest,
    this.pass = 0,
    this.path = const [],
    this.health = const {},
    this.buffs = const {},
    this.offer = const [],
    this.rerolls = 0,
    this.wins = 0,
    this.skips = 0,
    this.merit = 0,
    this.bought = const {},
    this.isOver = false,
  });

  final int period;
  final int seed;

  /// Lực chiến và cấp của đội mạnh nhất lúc khởi hành; địch tính theo số này
  /// tới hết chuyến.
  final int power;
  final int level;

  /// Tướng mượn đi cùng chuyến.
  final String guestId;

  /// Kỷ lục trước chuyến này, để biết chuyến này có lập kỷ lục không.
  final int previousBest;

  final int pass;

  /// Chặng đã chọn ở từng tầng của quan này.
  final List<int> path;

  /// Phần máu còn lại; không có là đầy, 0 là đã gục.
  final Map<String, double> health;

  /// Cấp của từng bùa.
  final Map<String, int> buffs;

  /// Các bùa đang chờ chọn; phải chọn xong mới đi tiếp.
  final List<String> offer;
  final int rerolls;
  final int wins;

  /// Số trận thường được bỏ qua.
  final int skips;

  /// Quân công kiếm được trong chuyến.
  final int merit;

  /// Các món đã mua ở Thương Nhân của chặng này.
  final Set<int> bought;
  final bool isOver;

  /// Số chặng đã qua từ đầu chuyến.
  int get steps => pass * PassRules.layers + path.length;

  double healthOf(String heroId) => health[heroId] ?? 1;
  bool hasFallen(String heroId) => healthOf(heroId) <= 0;
  List<String> get fallen => [
    for (final MapEntry(:key, :value) in health.entries)
      if (value <= 0) key,
  ];

  /// Đi qua một chặng.
  PassRun advance(int node, {required int passes}) {
    final next = [...path, node];
    final isPassDone = next.length == PassRules.layers;
    final isLast = isPassDone && pass == passes - 1;
    return copyWith(
      pass: isPassDone && !isLast ? pass + 1 : pass,
      path: isPassDone && !isLast ? const [] : next,
      bought: const {},
      isOver: isLast,
    );
  }

  /// Cộng [ratio] máu cho mọi người còn đứng, kể cả tướng đang ở nhà.
  PassRun heal(double ratio) => copyWith(
    health: {
      for (final MapEntry(:key, :value) in health.entries)
        if (value <= 0) key: 0 else if (value + ratio < 1) key: value + ratio,
    },
  );

  /// Trừ máu của cả [team], không làm ai gục.
  PassRun hurt(double ratio, Iterable<String> team) => copyWith(
    health: {
      ...health,
      for (final id in team)
        if (!hasFallen(id)) id: max(0.01, healthOf(id) - ratio),
    },
  );

  PassRun revive(String heroId, double ratio) =>
      hasFallen(heroId) ? copyWith(health: {...health, heroId: ratio}) : this;

  PassRun take(String buffId) => copyWith(
    buffs: {...buffs, buffId: min(PassBuff.maxLevel, (buffs[buffId] ?? 0) + 1)},
    offer: const [],
  );

  /// Áp dụng phần không cần chọn thêm gì của một lựa chọn.
  PassRun apply(PassEffect effect, Iterable<String> team) {
    var run = this;
    if (effect.hurt > 0) run = run.hurt(effect.hurt / 100, team);
    if (effect.heal > 0) run = run.heal(effect.heal / 100);
    return run.copyWith(
      rerolls: run.rerolls + effect.rerolls,
      skips: run.skips + (effect.skipsBattle ? 1 : 0),
    );
  }

  PassRun copyWith({
    int? pass,
    List<int>? path,
    Map<String, double>? health,
    Map<String, int>? buffs,
    List<String>? offer,
    int? rerolls,
    int? wins,
    int? skips,
    int? merit,
    Set<int>? bought,
    bool? isOver,
  }) => PassRun(
    period: period,
    seed: seed,
    power: power,
    level: level,
    guestId: guestId,
    previousBest: previousBest,
    pass: pass ?? this.pass,
    path: path ?? this.path,
    health: health ?? this.health,
    buffs: buffs ?? this.buffs,
    offer: offer ?? this.offer,
    rerolls: rerolls ?? this.rerolls,
    wins: wins ?? this.wins,
    skips: skips ?? this.skips,
    merit: merit ?? this.merit,
    bought: bought ?? this.bought,
    isOver: isOver ?? this.isOver,
  );
}

/// Phần lưu của Vượt Quan.
class PassLog {
  const PassLog({
    this.run,
    this.best = 0,
    this.week = 0,
    this.purchases = const {},
  });

  final PassRun? run;

  /// Số chặng xa nhất từng tới.
  final int best;

  /// Tuần của [purchases].
  final int week;
  final Map<String, int> purchases;

  /// Số lần đã mua trong tuần [now]. Lùi giờ sang tuần cũ thì vẫn tính.
  int boughtIn(int now, String key) => _isStale(now) ? 0 : purchases[key] ?? 0;

  PassLog buy(int now, String key) => PassLog(
    run: run,
    best: best,
    week: _isStale(now) ? now : week,
    purchases: {if (!_isStale(now)) ...purchases, key: boughtIn(now, key) + 1},
  );

  bool _isStale(int now) => now > week || week - now > 1;

  PassLog withRun(PassRun run) => PassLog(
    run: run,
    best: max(best, run.steps),
    week: week,
    purchases: purchases,
  );
}
