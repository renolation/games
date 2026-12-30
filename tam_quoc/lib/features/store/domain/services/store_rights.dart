import 'dart:math';

import '../../../../core/entities/reward.dart';
import '../../../../core/time/game_day.dart';
import '../entities/purchase.dart';
import '../entities/store_book.dart';
import '../entities/store_catalog.dart';

/// Một phần quà theo mốc. [isReached] là đã đủ điều kiện, chưa xét đã nhận.
typedef StoreGift = ({String key, Reward reward, bool isReached});

enum PurchaseBlock { none, soldOut, notOpen, owned, overLimit, waiting }

/// Điểm khi làm đủ nhiệm vụ một ngày, không kể video.
const fullDayPoints = 100;

/// Mọi quyền tính lại từ danh sách giao dịch, nên không có cờ "đã mua" nào phải
/// giữ khớp với danh sách.
class StoreRights {
  StoreRights({
    required this.catalog,
    required this.book,
    required this.now,
    required this.stagesCleared,
    this.countsTests = true,
  }) : today = GameDay.of(now);

  final StoreCatalog catalog;
  final StoreBook book;
  final DateTime now;
  final GameDay today;

  /// Số ải Thường đã qua.
  final int stagesCleared;

  /// Bản phát hành không tính giao dịch thử, dù file lưu có mang theo.
  final bool countsTests;

  late final List<Purchase> paid = [
    for (final it in book.purchases)
      if (it.state == PurchaseState.granted && (countsTests || !it.isTest)) it,
  ];

  /// Cùng tình trạng nhưng bỏ mọi giao dịch thử.
  late final StoreRights withoutTests = StoreRights(
    catalog: catalog,
    book: book,
    now: now,
    stagesCleared: stagesCleared,
    countsTests: false,
  );

  Iterable<Purchase> _paidFor(ProductKind kind) =>
      paid.where((it) => catalog.products[it.productId]?.kind == kind);

  // VIP

  int get vipPoints =>
      book.freeVipPoints + paid.fold(0, (sum, it) => sum + it.price) ~/ 1000;
  int get vipLevel => catalog.vipLevelAt(vipPoints);

  /// Quyền đang có, đã cộng Thẻ Tháng và Thẻ Trọn Đời.
  late final VipPerks vipPerks = catalog.perksAt(vipLevel);
  int get idleHours =>
      vipPerks.idleHours + (hasMonthCard ? catalog.monthCardIdleHours : 0);
  int get towerTurns =>
      vipPerks.towerTurns + (hasLifeCard ? catalog.lifeCardTowerTurns : 0);

  // Thẻ

  bool get hasLifeCard => _paidFor(ProductKind.lifeCard).isNotEmpty;

  bool get hasMonthCard => monthCardDaysLeft > 0;
  int get monthCardDaysLeft => _daysLeft(_cards, catalog.monthCardDays);

  /// Số ngày quà Thẻ Tháng lấy được bây giờ. Quên mở game thì ngày đó vẫn còn.
  int get monthCardWaiting => max(0, monthCardReady - book.cardDays);
  int get monthCardReady => _daysReady(_cards, catalog.monthCardDays);

  /// Gói ngọc kèm thu nhập mỗi ngày: đếm ngày riêng với Thẻ Tháng, nên có cả
  /// hai thì cộng dồn; mua lại cùng gói thì chỉ nối thêm ngày.
  int get packDaysLeft => _daysLeft(_incomePacks, catalog.incomeDays);
  int get packWaiting => max(0, packReady - book.packDays);
  int get packReady => _daysReady(_incomePacks, catalog.incomeDays);

  late final List<Purchase> _cards = _byTime(_paidFor(ProductKind.monthCard));
  late final List<Purchase> _incomePacks = _byTime(
    paid.where((it) => it.productId == catalog.incomePack.id),
  );

  static List<Purchase> _byTime(Iterable<Purchase> purchases) =>
      purchases.toList()..sort((a, b) => a.time.compareTo(b.time));

  /// Giờ máy chạy lùi thì số ngày còn lại không vượt quá số đã mua.
  int _daysLeft(List<Purchase> purchases, int days) {
    var end = 0;
    for (final it in purchases) {
      end = max(end, GameDay.of(it.time).number) + days;
    }
    return (end - today.number).clamp(0, purchases.length * days);
  }

  /// Số ngày quà đã tới hạn của mọi lần mua, kể cả ngày đã nhận. Mua khi lần
  /// trước chưa hết thì tính tiếp vào sau.
  int _daysReady(List<Purchase> purchases, int days) {
    var ready = 0;
    var end = 0;
    for (final it in purchases) {
      final start = max(end, GameDay.of(it.time).number);
      end = start + days;
      ready += (today.number - start + 1).clamp(0, days);
    }
    return ready;
  }

  bool get canClaimLifeCard =>
      hasLifeCard && today.startsAfter(book.lifeCardDay);

  // Quỹ, Chiến Lệnh

  bool get hasFund => _paidFor(ProductKind.fund).isNotEmpty;

  /// Mùa đang chạy. Giờ máy lùi thì vẫn ở mùa đã ghi.
  int get season => max(book.season, catalog.seasonOf(today.number));
  bool get hasPass => hasPassIn(season);
  bool hasPassIn(int season) =>
      _paidFor(ProductKind.pass).any((it) => it.period == season);
  int get seasonDaysLeft => ((season + 1) * catalog.passDays - today.number)
      .clamp(0, catalog.passDays);
  int get passLevel => min(
    catalog.passFree.length,
    book.passPoints ~/ catalog.passPointsPerLevel,
  );

  /// Cấp tới được nếu làm đủ nhiệm vụ từ hôm nay tới hết mùa. Điểm hôm nay đã
  /// kiếm thì không tính hai lần.
  int get passReach => min(
    catalog.passFree.length,
    (book.passPoints - book.questPoints + seasonDaysLeft * fullDayPoints).clamp(
          book.passPoints,
          double.infinity,
        ) ~/
        catalog.passPointsPerLevel,
  );

  /// Mua lúc này thì không còn kịp lấy hết quà của mùa.
  bool get isPassLate => passReach < catalog.passFree.length;

  List<StoreGift> get fundGifts => [
    for (final step in catalog.fund)
      (
        key: 'fund.${step.stage}',
        reward: step.reward,
        isReached: hasFund && stagesCleared >= step.stage,
      ),
  ];

  List<StoreGift> passGifts({required bool isPaid}) {
    final season = book.season;
    return [
      for (final (index, reward)
          in (isPaid ? catalog.passPaid : catalog.passFree).indexed)
        (
          key: 'pass.$season.${isPaid ? 'paid' : 'free'}.${index + 1}',
          reward: reward,
          isReached: passLevel > index && (!isPaid || hasPassIn(season)),
        ),
    ];
  }

  // Quà theo số tiền

  /// Ngày mà tổng nạp chạm [price]; null khi chưa chạm.
  GameDay? _dayReaching(int price) {
    var total = 0;
    for (final it in [...paid]..sort((a, b) => a.time.compareTo(b.time))) {
      total += it.price;
      if (total >= price) return GameDay.of(it.time);
    }
    return null;
  }

  /// Quà nạp lần đầu của từng mức, mỗi mức ba ngày.
  List<List<StoreGift>> get firstGifts => [
    for (final tier in catalog.firstPay)
      () {
        final start = _dayReaching(tier.price);
        return [
          for (final (day, reward) in tier.days.indexed)
            (
              key: 'first.${tier.price}.$day',
              reward: reward,
              isReached: start != null && today.daysSince(start) >= day,
            ),
        ];
      }(),
  ];

  static int monthOf(DateTime time) {
    final local = time.toLocal();
    return local.year * 100 + local.month;
  }

  int spentIn(int month) => paid
      .where((it) => monthOf(it.time) == month)
      .fold(0, (sum, it) => sum + it.price);

  int get spentThisMonth => spentIn(monthOf(now));

  List<StoreGift> monthGifts(int month) => [
    for (final step in catalog.monthTotals)
      (
        key: 'month.$month.${step.price}',
        reward: step.reward,
        isReached: spentIn(month) >= step.price,
      ),
  ];

  List<StoreGift> get vipGifts => [
    for (final (index, tier) in catalog.vip.indexed)
      (
        key: 'vip.${index + 1}',
        reward: tier.reward,
        isReached: vipLevel > index,
      ),
  ];

  static const ssrChoice = 'vip.ssr';
  bool get canChooseSsr =>
      vipPerks.canChooseSsr && !book.claims.contains(ssrChoice);
  bool get canChooseSr =>
      vipPerks.canChooseSr &&
      (today.week > book.heroWeek || book.heroWeek - today.week > 1);

  Iterable<StoreGift> get allGifts => [
    ...fundGifts,
    ...passGifts(isPaid: false),
    ...passGifts(isPaid: true),
    for (final tier in firstGifts) ...tier,
    for (final month in {for (final it in paid) monthOf(it.time)})
      ...monthGifts(month),
    ...vipGifts,
  ];

  bool canClaim(StoreGift gift) =>
      gift.isReached && !book.claims.contains(gift.key);

  // Mua

  /// Dưới tuổi, hoặc chưa cho biết năm sinh, thì dùng mức thấp nhất.
  bool get isMinor {
    final year = book.birthYear;
    return year == null || now.year - year < catalog.adultAge;
  }

  int? get monthlyLimit {
    if (!isMinor) return book.monthlyLimit;
    return min(book.monthlyLimit ?? catalog.limits.first, catalog.limits.first);
  }

  /// Đã chi trong tháng, tính cả lần đang chờ cửa hàng trả lời.
  int get committedThisMonth => book.purchases
      .where(
        (it) =>
            it.state != PurchaseState.refunded &&
            (countsTests || !it.isTest) &&
            monthOf(it.time) == monthOf(now),
      )
      .fold(0, (sum, it) => sum + it.price);

  /// Kỳ mà một lần mua lúc này thuộc về.
  int periodOf(ProductKind kind) => switch (kind) {
    ProductKind.daily => max(today.number, _lastPeriod(kind)),
    ProductKind.weekly => max(today.week, _lastPeriod(kind)),
    ProductKind.pass => season,
    _ => 0,
  };

  /// Giờ máy lùi một ngày thì vẫn thuộc kỳ đã mua; lùi xa hơn là do trước đó bị
  /// chỉnh tới tương lai, tính theo giờ hiện tại.
  int _lastPeriod(ProductKind kind) {
    final now = kind == ProductKind.daily ? today.number : today.week;
    return book.purchases
        .where((it) => catalog.products[it.productId]?.kind == kind)
        .map((it) => it.period)
        .where((period) => period - now <= 1)
        .fold(0, max);
  }

  int boughtInPeriod(StoreProduct product) => book.purchases
      .where(
        (it) =>
            it.productId == product.id &&
            it.state != PurchaseState.refunded &&
            it.period == periodOf(product.kind),
      )
      .length;

  /// Thời gian còn lại của gói phá ải; null khi chưa mở hoặc đã hết giờ.
  Duration? stageOfferLeft(int chapter) {
    final start = book.stageOffers[chapter];
    if (start == null) return null;
    final passed = now.difference(start);
    if (passed >= catalog.stageOfferTime) return null;
    return passed.isNegative
        ? catalog.stageOfferTime
        : catalog.stageOfferTime - passed;
  }

  /// Gói ngọc này chưa mua lần nào thì tặng thêm một phần bằng phần mua.
  bool doubles(StoreProduct product) =>
      product.kind == ProductKind.jade &&
      !paid.any((it) => it.productId == product.id);

  PurchaseBlock blockOf(StoreProduct product) {
    final isWaiting = book.purchases.any(
      (it) =>
          it.productId == product.id &&
          (it.state == PurchaseState.pending ||
              it.state == PurchaseState.verified),
    );
    if (isWaiting) return PurchaseBlock.waiting;
    final isOwned = switch (product.kind) {
      ProductKind.lifeCard => hasLifeCard,
      ProductKind.fund => hasFund,
      ProductKind.pass => hasPass,
      _ => false,
    };
    if (isOwned) return PurchaseBlock.owned;
    if (product.limit > 0 && boughtInPeriod(product) >= product.limit) {
      return PurchaseBlock.soldOut;
    }
    if (product.kind == ProductKind.stage &&
        stageOfferLeft(product.chapter) == null) {
      return PurchaseBlock.notOpen;
    }
    final limit = monthlyLimit;
    if (limit != null && committedThisMonth + product.price > limit) {
      return PurchaseBlock.overLimit;
    }
    return PurchaseBlock.none;
  }
}
