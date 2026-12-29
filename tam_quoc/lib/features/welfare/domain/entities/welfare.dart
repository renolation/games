import '../../../../core/entities/reward.dart';
import '../../../../core/time/game_day.dart';

/// Quà điểm danh, đăng nhập và online.
class WelfareRules {
  const WelfareRules({
    required this.signDays,
    required this.signRewards,
    required this.signBonusEvery,
    required this.signBonus,
    required this.loginRewards,
    required this.onlineChests,
  });

  /// Số ngày của một vòng điểm danh.
  final int signDays;

  /// Quà lặp lại lần lượt theo ngày.
  final List<Reward> signRewards;
  final int signBonusEvery;
  final Reward signBonus;

  /// Quà theo ngày đăng nhập, chỉ có một lần.
  final List<Reward> loginRewards;
  final List<({Duration after, Reward reward})> onlineChests;

  Reward signRewardAt(int index) => signRewards[index % signRewards.length];

  /// Quà của lần điểm danh thứ [count], tính từ 1.
  Reward signRewardFor(int count) =>
      signRewardAt((count - 1) % signDays) +
      (isBonusSign(count) ? signBonus : Reward.none);

  bool isBonusSign(int count) => count % signBonusEvery == 0;
}

/// Phần đã nhận của người chơi. Bất biến.
class Welfare {
  const Welfare({
    this.signDay = const GameDay(0),
    this.signs = 0,
    this.loginDay = const GameDay(0),
    this.logins = 0,
    this.loginClaims = 0,
    this.onlineDay = const GameDay(0),
    this.online = Duration.zero,
    this.onlineClaims = const {},
  });

  static const loginDays = 8;

  /// Lần điểm danh gần nhất, và tổng số lần.
  final GameDay signDay;
  final int signs;

  /// Ngày mở game gần nhất, số ngày đã mở game và số quà đã nhận.
  final GameDay loginDay;
  final int logins;
  final int loginClaims;

  /// Thời gian chơi của [onlineDay] và các rương đã mở.
  final GameDay onlineDay;
  final Duration online;
  final Set<int> onlineClaims;

  bool canSign(GameDay today) => today.startsAfter(signDay);

  bool get canClaimLogin => loginClaims < logins;
  bool get hasAllLogins => loginClaims >= loginDays;

  Welfare sign(GameDay today) => copyWith(signDay: today, signs: signs + 1);

  Welfare claimLogin() => copyWith(loginClaims: loginClaims + 1);

  Welfare claimOnline(int chest) =>
      copyWith(onlineClaims: {...onlineClaims, chest});

  Welfare play(Duration time) => copyWith(online: online + time);

  /// Ghi nhận mở game hôm nay và đếm lại giờ chơi từ đầu.
  Welfare startDay(GameDay today) => copyWith(
    loginDay: today.startsAfter(loginDay) ? today : loginDay,
    logins: today.startsAfter(loginDay) && logins < loginDays
        ? logins + 1
        : logins,
    onlineDay: today,
    online: Duration.zero,
    onlineClaims: const {},
  );

  Welfare copyWith({
    GameDay? signDay,
    int? signs,
    GameDay? loginDay,
    int? logins,
    int? loginClaims,
    GameDay? onlineDay,
    Duration? online,
    Set<int>? onlineClaims,
  }) => Welfare(
    signDay: signDay ?? this.signDay,
    signs: signs ?? this.signs,
    loginDay: loginDay ?? this.loginDay,
    logins: logins ?? this.logins,
    loginClaims: loginClaims ?? this.loginClaims,
    onlineDay: onlineDay ?? this.onlineDay,
    online: online ?? this.online,
    onlineClaims: onlineClaims ?? this.onlineClaims,
  );
}
