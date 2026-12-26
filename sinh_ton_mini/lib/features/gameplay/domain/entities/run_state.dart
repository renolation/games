import '../balance.dart';
import '../shop.dart';
import 'adventure_map.dart';
import 'character_bonus.dart';
import 'loadout.dart';
import 'run_wallet.dart';
import 'stat_type.dart';
import 'upgrade_card.dart';
import 'weapon.dart';

/// Ván đang ở đâu. Mỗi giá trị ứng với đúng một overlay trên màn chơi.
enum RunPhase {
  playing,
  levelCleared,
  levelUp,
  shop,
  paused,
  reviving,
  finished,
}

enum RunEnding { won, died, timeUp, abandoned }

/// Phần trạng thái ván đổi theo sự kiện. Vị trí, đạn, địch đổi theo frame nên
/// nằm trong component Flame, không nằm ở đây.
class RunState {
  const RunState._({
    required this.phase,
    required this.wave,
    required this.secondsLeft,
    required this.loadout,
    required this.wallet,
    required this.hp,
    required this.kills,
    required this.cards,
    required this.shop,
    required this.ending,
    required this.usedRewardedAd,
    required this.videoCoins,
    required this.bossHp,
    required this.mapIndex,
    required this.unlockedNewMap,
    this.gemsThisWave = 0,
    this.gemsLeftBehind = 0,
    this.gemsCollected = 0,
    this.levelsCleared = 0,
    this.itemsBought = 0,
    this.weaponsMerged = 0,
    this.killsByGroup = const {},
    this.clearStreak = 0,
    this.noReviveStreak = 0,
    this.usedRevive = false,
    this.runStarMask = 0,
    this.newStarMask = 0,
    this.starCoins = 0,
  });

  factory RunState.start({
    CharacterBonus character = const CharacterBonus(),
    WeaponType firstWeapon = WeaponType.pistol,
    Map<StatType, double> permanentBonus = const {},
    int startingGems = 0,
    int mapIndex = 0,
  }) {
    final loadout = Loadout(
      character: character,
      weapons: [Weapon(firstWeapon)],
      permanentBonus: permanentBonus,
    );
    return RunState._(
      phase: RunPhase.playing,
      wave: 1,
      secondsLeft: Balance.waveSeconds.first,
      loadout: loadout,
      wallet: RunWallet(gems: startingGems),
      hp: loadout.stats.maxHp,
      kills: 0,
      cards: const [],
      shop: null,
      ending: null,
      usedRewardedAd: false,
      videoCoins: 0,
      bossHp: Balance.adventureMaps[mapIndex].bossHp.round(),
      mapIndex: mapIndex,
      unlockedNewMap: false,
    );
  }

  /// Chơi tiếp một ván Phiêu lưu đang dở từ đầu màn [wave]. Máu đầy lại, cửa
  /// hàng và thẻ nâng cấp bắt đầu sạch như mọi màn mới.
  factory RunState.resume({
    required int mapIndex,
    required int wave,
    required Loadout loadout,
    required RunWallet wallet,
    bool usedRevive = false,
  }) => RunState._(
    phase: RunPhase.playing,
    wave: wave,
    secondsLeft: Balance.waveSeconds[wave - 1],
    loadout: loadout,
    wallet: wallet,
    hp: loadout.stats.maxHp,
    kills: 0,
    cards: const [],
    shop: null,
    ending: null,
    usedRewardedAd: false,
    videoCoins: 0,
    bossHp: Balance.adventureMaps[mapIndex].bossHp.round(),
    mapIndex: mapIndex,
    unlockedNewMap: false,
    // Ván dở đã từng hồi sinh thì không còn cơ hội lấy sao 2 (không hồi sinh).
    usedRevive: usedRevive,
  );

  final RunPhase phase;

  /// Đợt đang chơi hoặc vừa chơi xong, đếm từ 1.
  final int wave;

  /// Số giây còn lại của đợt.
  final int secondsLeft;
  final Loadout loadout;
  final RunWallet wallet;
  final int hp;
  final int kills;

  /// Các thẻ nâng cấp đang chờ chọn.
  final List<UpgradeCard> cards;

  /// Cửa hàng gần nhất, giữ lại qua đợt sau để nhớ món đang giữ. null trước
  /// lần mở đầu tiên.
  final Shop? shop;

  /// null khi ván chưa kết thúc.
  final RunEnding? ending;

  /// Đã nhận thưởng từ ít nhất một quảng cáo trong ván.
  final bool usedRewardedAd;

  /// Xu nhận từ video ở màn kết quả, chỉ để hiện cho người chơi.
  final int videoCoins;

  /// Máu còn lại của trùm, chỉ có nghĩa ở đợt trùm.
  final int bossHp;

  /// Bản đồ Phiêu lưu của ván, đếm từ 0. Không đổi trong một ván.
  final int mapIndex;

  /// Bản đồ của ván, kèm hệ số máu, sát thương và máu trùm.
  AdventureMap get map => Balance.adventureMaps[mapIndex];

  /// Ván thắng này vừa mở một bản đồ mới. Chỉ đúng ở màn kết quả.
  final bool unlockedNewMap;

  /// Ngọc (tính theo giá trị) đã nhặt trong màn đang chơi; về 0 ở mỗi màn mới.
  /// Chỉ dùng để hiện ở màn "Qua màn".
  final int gemsThisWave;

  /// Ngọc còn trên sân lúc hết màn, biến mất không bay về. Đặt ở [clearWave].
  final int gemsLeftBehind;

  /// Tổng số viên ngọc nhặt trong ván (giá trị gốc, chưa nhân Thêm ngọc). Cho
  /// nhiệm vụ "nhặt ngọc".
  final int gemsCollected;

  /// Số màn qua được trong ván (gồm cả hạ trùm). Cho nhiệm vụ "qua màn".
  final int levelsCleared;

  /// Số đồ đã mua ở cửa hàng. Cho nhiệm vụ "mua món".
  final int itemsBought;

  /// Số lần ghép vũ khí. Cho nhiệm vụ "ghép vũ khí".
  final int weaponsMerged;

  /// Số quái hạ theo từng nhóm vũ khí. Cho nhiệm vụ "hạ quái bằng một nhóm".
  final Map<WeaponGroup, int> killsByGroup;

  /// Chuỗi màn qua liền hiện tại chưa hồi sinh; về 0 khi hồi sinh.
  final int clearStreak;

  /// Chuỗi màn qua liền dài nhất chưa hồi sinh trong ván.
  final int noReviveStreak;

  /// Ván này đã hồi sinh ít nhất một lần. Theo suốt ván (kể cả qua checkpoint)
  /// để tính sao 2.
  final bool usedRevive;

  /// Ba sao đạt được ở ván thắng này (bit 0 hạ trùm, 1 không hồi sinh, 2 còn
  /// nửa máu). Chỉ có nghĩa ở màn Xong map.
  final int runStarMask;

  /// Trong [runStarMask], những sao lần đầu đạt (được cộng xu).
  final int newStarMask;

  /// Xu nhận từ các sao mới của ván này.
  final int starCoins;

  /// Số quái hạ nhiều nhất bằng một nhóm vũ khí.
  int get bestGroupKills =>
      killsByGroup.values.fold(0, (best, n) => n > best ? n : best);

  int get maxHp => loadout.stats.maxHp;

  /// Chỉ tính thời gian trong đợt, không tính lúc nâng cấp hay mua hàng.
  int get secondsSurvived =>
      Balance.waveSeconds.take(wave).reduce((a, b) => a + b) - secondsLeft;

  int get score =>
      kills * Balance.scorePerKill + secondsSurvived * Balance.scorePerSecond;

  int get coins => score ~/ Balance.scorePerCoin;

  RunState copyWith({
    RunPhase? phase,
    int? wave,
    int? secondsLeft,
    Loadout? loadout,
    RunWallet? wallet,
    int? hp,
    int? kills,
    List<UpgradeCard>? cards,
    Shop? shop,
    RunEnding? ending,
    bool? usedRewardedAd,
    int? videoCoins,
    int? bossHp,
    int? mapIndex,
    bool? unlockedNewMap,
    int? gemsThisWave,
    int? gemsLeftBehind,
    int? gemsCollected,
    int? levelsCleared,
    int? itemsBought,
    int? weaponsMerged,
    Map<WeaponGroup, int>? killsByGroup,
    int? clearStreak,
    int? noReviveStreak,
    bool? usedRevive,
    int? runStarMask,
    int? newStarMask,
    int? starCoins,
  }) => RunState._(
    phase: phase ?? this.phase,
    wave: wave ?? this.wave,
    secondsLeft: secondsLeft ?? this.secondsLeft,
    loadout: loadout ?? this.loadout,
    wallet: wallet ?? this.wallet,
    hp: hp ?? this.hp,
    kills: kills ?? this.kills,
    cards: cards ?? this.cards,
    shop: shop ?? this.shop,
    ending: ending ?? this.ending,
    usedRewardedAd: usedRewardedAd ?? this.usedRewardedAd,
    videoCoins: videoCoins ?? this.videoCoins,
    bossHp: bossHp ?? this.bossHp,
    mapIndex: mapIndex ?? this.mapIndex,
    unlockedNewMap: unlockedNewMap ?? this.unlockedNewMap,
    gemsThisWave: gemsThisWave ?? this.gemsThisWave,
    gemsLeftBehind: gemsLeftBehind ?? this.gemsLeftBehind,
    gemsCollected: gemsCollected ?? this.gemsCollected,
    levelsCleared: levelsCleared ?? this.levelsCleared,
    itemsBought: itemsBought ?? this.itemsBought,
    weaponsMerged: weaponsMerged ?? this.weaponsMerged,
    killsByGroup: killsByGroup ?? this.killsByGroup,
    clearStreak: clearStreak ?? this.clearStreak,
    noReviveStreak: noReviveStreak ?? this.noReviveStreak,
    usedRevive: usedRevive ?? this.usedRevive,
    runStarMask: runStarMask ?? this.runStarMask,
    newStarMask: newStarMask ?? this.newStarMask,
    starCoins: starCoins ?? this.starCoins,
  );

  /// Loadout, cửa hàng và danh sách thẻ bất biến nên so theo tham chiếu là đủ.
  Object get _values => (
    phase,
    wave,
    secondsLeft,
    loadout,
    wallet,
    hp,
    kills,
    cards,
    shop,
    ending,
    usedRewardedAd,
    videoCoins,
    bossHp,
    mapIndex,
    unlockedNewMap,
    gemsThisWave,
    gemsLeftBehind,
    gemsCollected,
    levelsCleared,
    itemsBought,
    weaponsMerged,
    killsByGroup,
    clearStreak,
    noReviveStreak,
    usedRevive,
    runStarMask,
    newStarMask,
    starCoins,
  );

  @override
  bool operator ==(Object other) =>
      other is RunState && other._values == _values;

  @override
  int get hashCode => _values.hashCode;
}
