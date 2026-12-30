import '../../../../core/entities/reward.dart';
import '../../../../core/time/game_day.dart';
import 'purchase.dart';

/// Phần của cửa hàng nạp trong file lưu. [purchases] là gốc của mọi quyền; các
/// trường còn lại chỉ ghi quà nào đã nhận và điểm kiếm được không tốn tiền.
class StoreBook {
  const StoreBook({
    this.purchases = const [],
    this.claims = const {},
    this.cardDays = 0,
    this.packDays = 0,
    this.lifeCardDay = const GameDay(0),
    this.season = 0,
    this.passPoints = 0,
    this.pointsDay = const GameDay(0),
    this.questPoints = 0,
    this.videos = 0,
    this.freeVipPoints = 0,
    this.stageOffers = const {},
    this.popupDay = const GameDay(0),
    this.heroWeek = 0,
    this.monthlyLimit,
    this.birthYear,
    this.testGifts = Reward.none,
    this.testClaims = const {},
  });

  final List<Purchase> purchases;

  /// Mã các phần quà theo mốc đã nhận.
  final Set<String> claims;

  /// Số ngày Thẻ Tháng đã nhận quà, cộng dồn mọi thẻ đã mua.
  final int cardDays;

  /// Như [cardDays] nhưng của gói ngọc kèm thu nhập mỗi ngày.
  final int packDays;
  final GameDay lifeCardDay;

  /// Mùa Chiến Lệnh đang tính điểm.
  final int season;
  final int passPoints;

  /// Ngày của [questPoints] và [videos].
  final GameDay pointsDay;
  final int questPoints;
  final int videos;

  /// Điểm VIP từ nhiệm vụ và video.
  final int freeVipPoints;

  /// Lúc hạ trùm từng chương, để đếm giờ gói phá ải.
  final Map<int, DateTime> stageOffers;

  /// Ngày gần nhất đã hiện cửa sổ mời mua.
  final GameDay popupDay;

  /// Tuần gần nhất đã chọn tướng SR của VIP 9.
  final int heroWeek;

  /// Mức chi tối đa mỗi tháng tự đặt; null là không giới hạn.
  final int? monthlyLimit;
  final int? birthYear;

  /// Mọi thứ đã nhận nhờ mua thử, để trả lại khi xóa giao dịch thử.
  final Reward testGifts;

  /// Phần của [claims] chỉ nhận được nhờ mua thử.
  final Set<String> testClaims;

  Purchase? find(String id) =>
      purchases.where((purchase) => purchase.id == id).firstOrNull;

  bool get hasTests => purchases.any((purchase) => purchase.isTest);

  /// Thêm mới hoặc thay bản cùng mã.
  StoreBook put(Purchase purchase) => copyWith(
    purchases: find(purchase.id) == null
        ? [...purchases, purchase]
        : [
            for (final it in purchases)
              if (it.id == purchase.id) purchase else it,
          ],
  );

  StoreBook drop(String id) => copyWith(
    purchases: [
      for (final it in purchases)
        if (it.id != id) it,
    ],
  );

  StoreBook claim(String key, {required bool isTest}) => copyWith(
    claims: {...claims, key},
    testClaims: isTest ? {...testClaims, key} : null,
  );

  /// Hai trường này cho phép đặt về null nên không đi qua [copyWith].
  StoreBook withLimits({required int? monthlyLimit, required int? birthYear}) =>
      _copy(monthlyLimit: monthlyLimit, birthYear: birthYear);

  StoreBook copyWith({
    List<Purchase>? purchases,
    Set<String>? claims,
    int? cardDays,
    int? packDays,
    GameDay? lifeCardDay,
    int? season,
    int? passPoints,
    GameDay? pointsDay,
    int? questPoints,
    int? videos,
    int? freeVipPoints,
    Map<int, DateTime>? stageOffers,
    GameDay? popupDay,
    int? heroWeek,
    Reward? testGifts,
    Set<String>? testClaims,
  }) => _copy(
    purchases: purchases,
    claims: claims,
    cardDays: cardDays,
    packDays: packDays,
    lifeCardDay: lifeCardDay,
    season: season,
    passPoints: passPoints,
    pointsDay: pointsDay,
    questPoints: questPoints,
    videos: videos,
    freeVipPoints: freeVipPoints,
    stageOffers: stageOffers,
    popupDay: popupDay,
    heroWeek: heroWeek,
    testGifts: testGifts,
    testClaims: testClaims,
    monthlyLimit: monthlyLimit,
    birthYear: birthYear,
  );

  StoreBook _copy({
    required int? monthlyLimit,
    required int? birthYear,
    List<Purchase>? purchases,
    Set<String>? claims,
    int? cardDays,
    int? packDays,
    GameDay? lifeCardDay,
    int? season,
    int? passPoints,
    GameDay? pointsDay,
    int? questPoints,
    int? videos,
    int? freeVipPoints,
    Map<int, DateTime>? stageOffers,
    GameDay? popupDay,
    int? heroWeek,
    Reward? testGifts,
    Set<String>? testClaims,
  }) => StoreBook(
    purchases: purchases ?? this.purchases,
    claims: claims ?? this.claims,
    cardDays: cardDays ?? this.cardDays,
    packDays: packDays ?? this.packDays,
    lifeCardDay: lifeCardDay ?? this.lifeCardDay,
    season: season ?? this.season,
    passPoints: passPoints ?? this.passPoints,
    pointsDay: pointsDay ?? this.pointsDay,
    questPoints: questPoints ?? this.questPoints,
    videos: videos ?? this.videos,
    freeVipPoints: freeVipPoints ?? this.freeVipPoints,
    stageOffers: stageOffers ?? this.stageOffers,
    popupDay: popupDay ?? this.popupDay,
    heroWeek: heroWeek ?? this.heroWeek,
    testGifts: testGifts ?? this.testGifts,
    testClaims: testClaims ?? this.testClaims,
    monthlyLimit: monthlyLimit,
    birthYear: birthYear,
  );
}
