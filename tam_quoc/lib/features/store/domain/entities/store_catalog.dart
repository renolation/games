import '../../../../core/entities/reward.dart';

enum ProductKind {
  jade,
  monthCard,
  lifeCard,
  daily,
  weekly,
  stage,
  fund,
  pass;

  /// Mua một lần dùng mãi, khôi phục được khi đổi máy.
  bool get isPermanent => this == lifeCard || this == fund;
}

class StoreProduct {
  const StoreProduct({
    required this.id,
    required this.kind,
    required this.price,
    required this.reward,
    this.name,
    this.limit = 0,
    this.chapter = 0,
    this.incomeHours = 0,
  });

  final String id;
  final ProductKind kind;
  final int price;

  /// Phần nhận ngay khi mua.
  final Reward reward;

  /// Tên gói; null thì màn tự đặt tên theo loại.
  final String? name;

  /// Số lần mua trong một kỳ, 0 là không giới hạn.
  final int limit;

  /// Chương mà gói phá ải thuộc về.
  final int chapter;

  /// Mỗi ngày tặng thu nhập bằng chừng này giờ treo máy, 0 là không có.
  final int incomeHours;
}

typedef VipTier = ({int points, Reward reward, VipPerks perks});
typedef FirstPayTier = ({int price, String heroId, List<Reward> days});

/// Quyền của một cấp VIP. Chỉ cộng thêm, không khóa thứ gì đang miễn phí.
class VipPerks {
  const VipPerks({
    this.idleHours = 0,
    this.towerTurns = 0,
    this.arenaTurns = 0,
    this.goldPercent = 0,
    this.expPercent = 0,
    this.freeGift = 1,
    this.canChooseSr = false,
    this.canChooseSsr = false,
  });

  final int idleHours;
  final int towerTurns;
  final int arenaTurns;
  final int goldPercent;
  final int expPercent;

  /// Quà miễn phí mỗi ngày được nhân mấy lần.
  final int freeGift;
  final bool canChooseSr;
  final bool canChooseSsr;

  /// Cấp cao giữ mọi quyền của cấp thấp; cùng loại thì lấy mức lớn hơn.
  VipPerks merge(VipPerks other) {
    int most(int a, int b) => a > b ? a : b;
    return VipPerks(
      idleHours: most(idleHours, other.idleHours),
      towerTurns: most(towerTurns, other.towerTurns),
      arenaTurns: most(arenaTurns, other.arenaTurns),
      goldPercent: most(goldPercent, other.goldPercent),
      expPercent: most(expPercent, other.expPercent),
      freeGift: most(freeGift, other.freeGift),
      canChooseSr: canChooseSr || other.canChooseSr,
      canChooseSsr: canChooseSsr || other.canChooseSsr,
    );
  }
}

/// Mọi gói, mốc và quyền của cửa hàng nạp.
class StoreCatalog {
  const StoreCatalog({
    required this.products,
    required this.monthCardDays,
    required this.monthCardJade,
    required this.monthCardIdleHours,
    required this.lifeCardJade,
    required this.lifeCardTowerTurns,
    required this.incomeDays,
    required this.freeGift,
    required this.stageOfferTime,
    required this.fund,
    required this.passDays,
    required this.passPointsPerLevel,
    required this.passFree,
    required this.passPaid,
    required this.firstPay,
    required this.monthTotals,
    required this.vip,
    required this.questVipPoints,
    required this.videoVipPoints,
    required this.vipVideos,
    required this.weeklySr,
    required this.limits,
    required this.adultAge,
  });

  final Map<String, StoreProduct> products;
  final int monthCardDays;
  final int monthCardJade;
  final int monthCardIdleHours;
  final int lifeCardJade;
  final int lifeCardTowerTurns;

  /// Gói ngọc có `incomeHours` thì tặng trong chừng này ngày.
  final int incomeDays;
  final Reward freeGift;
  final Duration stageOfferTime;
  final List<({int stage, Reward reward})> fund;
  final int passDays;
  final int passPointsPerLevel;
  final List<Reward> passFree;
  final List<Reward> passPaid;
  final List<FirstPayTier> firstPay;
  final List<({int price, Reward reward})> monthTotals;
  final List<VipTier> vip;

  /// Điểm VIP miễn phí mỗi ngày: xong nhiệm vụ ngày, và mỗi video.
  final int questVipPoints;
  final int videoVipPoints;
  final int vipVideos;
  final List<String> weeklySr;

  /// Các mức giới hạn chi mỗi tháng, thấp nhất cũng là mức cho trẻ em.
  final List<int> limits;
  final int adultAge;

  Iterable<StoreProduct> of(ProductKind kind) =>
      products.values.where((product) => product.kind == kind);

  StoreProduct only(ProductKind kind) => of(kind).single;

  /// Gói ngọc có kèm thu nhập mỗi ngày.
  StoreProduct get incomePack =>
      of(ProductKind.jade).singleWhere((product) => product.incomeHours > 0);

  int vipLevelAt(int points) =>
      vip.where((tier) => points >= tier.points).length;

  VipPerks perksAt(int level) => vip
      .take(level)
      .fold(const VipPerks(), (sum, tier) => sum.merge(tier.perks));

  int seasonOf(int day) => day ~/ passDays;
}
