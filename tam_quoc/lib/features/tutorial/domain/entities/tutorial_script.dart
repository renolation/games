import '../../../../core/entities/reward.dart';

/// Điều người chơi đã làm được, để biết mục hay bước nào còn cần chỉ.
abstract interface class TutorialFacts {
  bool get isNamed;
  int get cleared;
  int get teamSize;
  int get wornGear;
  int get breakthroughs;
  bool get hasLost;
  bool owns(String heroId);
  bool isInTeam(String heroId);
  int levelOf(String heroId);
  bool isFinished(String sectionId);

  /// Việc phụ đã làm ít nhất một lần, theo tên trong `Activity`.
  bool hasDone(String activity);

  /// Có tướng chạm trần và đủ đồ để đột phá.
  bool get canBreakThrough;

  /// Có tướng đủ bản trùng để tăng sao.
  bool get canStarUp;

  /// Đủ đồ để rèn món rẻ nhất.
  bool get canForge;

  /// Số ải Khó đã qua.
  int get clearedHard;
}

/// Các điều kiện phải cùng đúng; rỗng là luôn đúng.
class TutorialCondition {
  const TutorialCondition(this._checks);

  static const always = TutorialCondition([]);

  final List<bool Function(TutorialFacts facts)> _checks;

  bool isMet(TutorialFacts facts) => _checks.every((check) => check(facts));

  static TutorialCondition parse(Map<String, Object?> json) =>
      TutorialCondition([
        for (final MapEntry(:key, :value) in json.entries) _check(key, value),
      ]);

  static bool Function(TutorialFacts) _check(String key, Object? value) =>
      switch ((key, value)) {
        ('named', final bool want) => (facts) => facts.isNamed == want,
        ('lost', final bool want) => (facts) => facts.hasLost == want,
        // Người tự đột phá trước cũng tính, không thì mục này và mọi mục đợi nó
        // không bao giờ tới lượt.
        ('canBreakThrough', true) => (
          facts,
        ) => facts.canBreakThrough || facts.breakthroughs > 0,
        ('canStarUp', final bool want) => (facts) => facts.canStarUp == want,
        ('canForge', final bool want) => (facts) => facts.canForge == want,
        ('clearedHard', final int count) => (
          facts,
        ) => facts.clearedHard >= count,
        ('cleared', final int count) => (facts) => facts.cleared >= count,
        ('teamSize', final int count) => (facts) => facts.teamSize >= count,
        ('wornGear', final int count) => (facts) => facts.wornGear >= count,
        ('breakthroughs', final int count) => (
          facts,
        ) => facts.breakthroughs >= count,
        ('owns', final String id) => (facts) => facts.owns(id),
        ('inTeam', final String id) => (facts) => facts.isInTeam(id),
        ('after', final String id) => (facts) => facts.isFinished(id),
        ('did', final String name) => (facts) => facts.hasDone(name),
        ('level', [final String id, final int level]) => (
          facts,
        ) => facts.levelOf(id) >= level,
        _ => throw FormatException('Unknown tutorial condition: $key=$value'),
      };
}

/// Một chỗ sáng và lời chỉ.
class TutorialStep {
  const TutorialStep({
    required this.spot,
    required this.text,
    this.label = '',
    this.tab,
    this.route,
    this.argument,
    this.done,
    this.when = TutorialCondition.always,
    this.opensRoute = false,
    this.isInfo = false,
    this.isPatient = false,
    this.untilDone = false,
    this.isOptional = false,
    this.waitsALittle = false,
    this.trainTo,
  });

  /// Viết ở `argument`: tướng trong đội đang chạm trần cấp.
  static const cappedHero = '@capped';

  /// Viết ở `argument`: tướng đủ bản trùng để tăng sao.
  static const starHero = '@star';

  /// Viết ở `argument`: tướng mạnh nhất trong đội.
  static const strongestHero = '@strongest';

  /// Tên của `CoachTarget`.
  final String spot;
  final String text;

  /// Chữ nhỏ ở góc, như `Bước 3/7`.
  final String label;

  /// Chỗ có nút này, để mở lại khi người chơi đang ở nơi khác.
  final String? tab;
  final String? route;
  final Object? argument;

  /// Đã đúng thì bỏ qua bước này.
  final TutorialCondition? done;

  /// Chưa đúng thì bước chờ, không chặn người chơi.
  final TutorialCondition when;

  /// Mở [route] ngay khi tới bước, không đợi người chơi tự đi tới.
  final bool opensRoute;

  /// Chỉ để đọc: chạm đâu cũng qua bước.
  final bool isInfo;

  /// Chờ bao lâu cũng được, như chờ trận đánh xong.
  final bool isPatient;

  /// Bấm nhiều lần cho tới khi [done] đúng.
  final bool untilDone;

  /// Nút không hiện thì đi tiếp, như cửa sổ người chơi đã tự đóng.
  final bool isOptional;

  /// Để người chơi ngắm kết quả vừa hiện rồi mới che màn, như tướng vừa rút
  /// hay trận vừa thắng.
  final bool waitsALittle;

  /// Nâng cả đội lên cấp này; một lần bấm nâng một tướng tới nơi, màn
  /// được mở theo tướng còn thiếu.
  /// [nextEnemy] là bằng cấp địch của ải kế.
  final int? trainTo;

  static const nextEnemy = 0;

  TutorialStep copyWith({
    String? spot,
    String? route,
    Object? argument,
    bool? opensRoute,
    int? trainTo,
  }) => TutorialStep(
    spot: spot ?? this.spot,
    text: text,
    label: label,
    tab: tab,
    route: route ?? this.route,
    argument: argument ?? this.argument,
    done: done,
    when: when,
    opensRoute: opensRoute ?? this.opensRoute,
    isInfo: isInfo,
    isPatient: isPatient,
    untilDone: untilDone,
    isOptional: isOptional,
    waitsALittle: waitsALittle,
    trainTo: trainTo ?? this.trainTo,
  );
}

/// Một mục hướng dẫn, chỉ chạy một lần.
class TutorialSection {
  const TutorialSection({
    required this.id,
    required this.when,
    required this.steps,
    this.gift = Reward.none,
    this.startGift = Reward.none,
    this.giftTitle,
    this.giftText,
    this.skipHeroes = const [],
    this.feature,
    this.leadsOn = false,
  }) : isReplay = false;

  /// Chỉ lại theo ý người chơi: không quà, không ghi tiến trình.
  const TutorialSection.replay(this.steps)
    : id = '',
      when = TutorialCondition.always,
      gift = Reward.none,
      startGift = Reward.none,
      giftTitle = null,
      giftText = null,
      skipHeroes = const [],
      feature = null,
      leadsOn = false,
      isReplay = true;

  final String id;
  final TutorialCondition when;
  final List<TutorialStep> steps;

  /// Quà khi xong hoặc khi bỏ qua mục.
  final Reward gift;

  /// Quà phát ngay khi mục bắt đầu, để có đồ mà làm theo.
  final Reward startGift;
  final String? giftTitle;
  final String? giftText;

  /// Tướng lẽ ra gặp trong mục, tặng khi người chơi bỏ qua.
  final List<String> skipHeroes;

  /// Tên tính năng vừa mở, để hiện màn giới thiệu trước mục.
  final ({String icon, String name, String text})? feature;

  /// Xong thì sang mục kế ngay, không đợi người chơi tự về bản đồ.
  final bool leadsOn;
  final bool isReplay;

  /// Người chơi đã tự làm hết trước khi được chỉ.
  bool isDone(TutorialFacts facts) => steps.every(
    (step) => step.isOptional || (step.done?.isMet(facts) ?? false),
  );
}
