import '../entities/activity.dart';
import '../entities/difficulty.dart';
import '../entities/formation_shape.dart';
import '../entities/game_resource.dart';
import '../entities/gear_traits.dart';
import '../entities/hero_traits.dart';
import '../entities/node_kind.dart';
import '../entities/reward.dart';

/// Toàn bộ chữ hiển thị cho người chơi.
abstract final class AppStrings {
  static const appName = 'Tam Quốc';

  // Dùng chung
  static const back = 'Quay lại';
  static const close = 'Đóng';
  static const hasNews = 'có việc mới';
  static const power = 'Lực chiến';
  static String stars(int count) => '$count sao';
  static String tenThousands(String amount) => '$amount vạn';

  static const goTo = 'Tới';
  static const claim = 'Nhận';
  static const claimed = 'Đã nhận';
  static const claimAll = 'Nhận Hết';
  static const inTeam = 'Chiến';
  static const profile = 'Thông tin nhân vật';
  static const locked = 'Chưa Mở';
  static const comingSoon = 'Công trình này sẽ mở trong bản cập nhật sau.';
  static const exchangeTitle = 'Đổi Ngọc Lấy Lệnh';
  static const exchangeAndDraw = 'Đổi Và Rút';
  static String exchangeOrders(int count, int have, int missing, String jade) =>
      'Rút $count lần cần $count lệnh, bạn có $have. '
      'Đổi $jade ngọc lấy $missing lệnh còn thiếu?';
  static String jadeAfter(String jade) => 'Sau khi đổi còn $jade ngọc.';
  static const cancel = 'Hủy';
  static const allFactions = 'Toàn';
  static const attack = 'Công';
  static const health = 'Máu';
  static const defense = 'Thủ';
  static const speed = 'Tốc độ';
  static String level(int level) => 'Cấp $level';
  static String filterBy(String name) => 'Lọc phe $name';

  static const skip = 'Bỏ qua';
  static const next = 'Tiếp';
  static const change = 'Đổi';
  static const rewards = 'Phần Thưởng';

  // Mở game
  static const tapToStart = 'Chạm để bắt đầu';
  static const tapToContinue = 'Chạm để tiếp';
  static const playsOffline = 'Chơi không cần mạng';
  static const prologue = [
    'Cuối đời Hán, trời hạn liền ba năm. Quân Khăn Vàng nổi lên khắp nơi, '
        'làng mạc bỏ hoang.',
    'Triều đình rối loạn, chư hầu mỗi người giữ một vùng. Ai cũng xưng là vì '
        'dân.',
    'Ở một thành nhỏ, có người mở cổng cho dân vào. Tướng giỏi bốn phương '
        'nghe tin tìm đến.',
  ];
  static const naming = 'Đặt Tên';
  static const namingHint = 'Chúa công xưng hô thế nào?';
  static const suggestedNames = [
    'Chúa công',
    'Trường Phong',
    'Hàn Sơn',
    'Bạch Vân',
    'Lạc Dương',
    'Thiên Lý',
  ];
  static const nameValid = 'Tên dùng được';
  static const nameTooShort = 'Cần ít nhất 2 chữ cái';
  static const pickFace = 'Chọn ảnh đại diện';
  static const changeLater = 'Đổi lại được trong Cá Nhân.';
  static const enterCity = 'Vào Thành';
  static const guideName = 'Gia Cát Lượng';
  static const newFeature = 'Mở Tính Năng Mới';
  static const goSee = 'Đi Tới';

  // Thành Chính
  static const cityRecruit = 'Điểm Tướng Đài';
  static const trials = 'Thí Luyện';

  // Bản đồ và ải
  static const allySide = 'Chúa công';
  static const challenge = 'Khiêu\nChiến';
  static const challengeButton = 'Khiêu Chiến';
  static const formation = 'Xếp Trận';
  static const chapters = 'Chương';
  static const difficultyLabel = 'Độ Khó';
  static const milestones = 'Tiến Độ';
  static const milestonesIcon = 'Thưởng Tiến Độ';
  static const firstReward = 'Thưởng lần đầu';
  static String chapterPrize(String prize) => 'Hạ trùm: $prize';
  static String prizeHero(String name) => 'nhận tướng $name';
  static String prizeShards(int count, String name) => '$count mảnh $name';
  static String prizeSsr(int count) => '$count mảnh SSR tự chọn';
  static String prizeOpens(String feature) => 'mở $feature';
  static const prizeLevelCap = 'mở trần cấp 180';
  static const versus = 'Đấu';
  static const campaignDone = 'Đã qua hết các ải ở độ khó này.';
  static const teamEmpty = 'Đội chưa có tướng. Vào Xếp Trận trước nhé.';
  static const milestoneWaiting = 'Chưa tới';
  static String difficulty(Difficulty difficulty) => switch (difficulty) {
    Difficulty.normal => 'Thường',
    Difficulty.hard => 'Khó',
    Difficulty.nightmare => 'Ác Mộng',
  };
  static String stageEnemy(String leader) => 'Quân $leader';
  static String stage(String label) => 'Ải $label';
  static String goToStage(String label) => 'Tới Ải $label';
  static String nextStage(String label) => 'Ải Kế $label';
  static String goalStage(String label) => 'Nhiệm vụ: qua ải $label';
  static String challengeStage(String label) => 'Khiêu chiến ải $label';
  static String chapterLevels(int chapter, int from, int to) =>
      'Chương $chapter · địch cấp $from-$to';
  static String chapterProgress(int cleared, int count) => '$cleared/$count ải';
  static String openAfterStage(String label) => 'Qua ải $label để mở';
  static String openAfterHardStage(String label, String difficulty) =>
      'Qua ải $label $difficulty để mở';
  static String lockedFeature(String name, String label) =>
      '$name: qua ải $label để mở.';
  static String bossHint(String name, String skill) =>
      'Trùm $name có chiêu $skill, nhớ giữ hàng trước.';
  static String healerHint(String name) =>
      'Địch có $name hồi máu, nên hạ trước.';
  static String enemyHint(int count, int level) =>
      'Địch có $count tướng, cấp $level.';
  static String allyPower(String power) => 'Ta: $power';
  static String enemyPower(String power) => 'Địch: $power';
  static String idleGain(String gold, String exp) =>
      'Qua ải: mỗi phút thêm $gold vàng, $exp kinh nghiệm.';
  static String currentStage(String label) => 'Đang ở ải $label';
  static String stagesLeft(int count) => 'còn $count ải';

  static const arena = 'Võ Đài';

  // Xếp trận
  static const formationTabs = ['Chinh Chiến', 'Võ Đài', 'Thí Luyện'];
  static const formationShape = 'Trận Hình';
  static const chooseShape = 'Chọn Trận Hình';
  static const quickFill = 'Ra Trận\nNhanh';
  static const save = 'Lưu';
  static const saved = 'Đã lưu đội hình';
  static const emptySlot = 'Trống';
  static const noHeroInTeam = 'Chưa có tướng';
  static const teamFull = 'Đội đã đủ 5 tướng. Chạm tướng rồi chạm ô để đổi.';
  static String shape(FormationShape shape) => switch (shape) {
    FormationShape.gale => 'Tật Phong',
    FormationShape.bastion => 'Kiên Bích',
    FormationShape.thunder => 'Lôi Đình',
    FormationShape.crane => 'Hạc Dực',
    FormationShape.guard => 'Ngự Thủ',
    FormationShape.arrow => 'Phong Thỉ',
  };
  static String slot(int slot) => 'Ô $slot';
  static String heroAt(String name, int slot) => '$name, ô $slot';
  static String pickSlotFor(String name) => '$name: chọn ô để đặt';
  static String sameFaction(int count, String faction, int bonus) =>
      bonus > 0 ? '$count tướng $faction, +$bonus%' : '$count tướng $faction';

  // Võ Tướng
  static const heroes = 'Võ Tướng';
  static const train = 'Bồi Dưỡng';
  static const starUp = 'Tăng Bậc';
  static const gear = 'Trang Bị';
  static const breakthroughReady = 'đã đủ cấp';
  static const goBreakthroughNow = 'Đi Đột Phá';
  static String levelNow(int level) => 'Cấp $level';
  static String levelCap(int cap) => 'Trần $cap';
  static String unlocksPassive(String name) => 'Mở $name';
  static String breakthroughAt(int level) => 'Đột phá khi đạt cấp $level.';
  static const starHint = 'Tăng sao bằng tướng trùng';
  static const starMax = 'Đã đủ 5 sao.';
  static const starSource =
      'Tướng trùng có khi Chiêu Mộ trúng tướng đã có, hoặc ghép mảnh.';
  static String starCopies(String name, int have, int need) =>
      'Tướng $name trùng: có $have, cần $need';
  static String starProgress(int have, int need) => 'Tăng Bậc $have/$need';

  // Trang bị
  static String gearSlot(GearSlot slot) => switch (slot) {
    GearSlot.weapon => 'Vũ Khí',
    GearSlot.headgear => 'Mũ',
    GearSlot.armor => 'Giáp',
    GearSlot.boots => 'Giày',
  };
  static String gearQuality(GearQuality quality) => switch (quality) {
    GearQuality.green => 'Phẩm Lục',
    GearQuality.blue => 'Phẩm Lam',
    GearQuality.purple => 'Phẩm Tím',
    GearQuality.orange => 'Phẩm Cam',
  };
  static String gearPower(GearSlot slot, int value) => switch (slot) {
    GearSlot.weapon => 'Công +$value',
    GearSlot.headgear => 'Máu +$value',
    GearSlot.armor => 'Thủ +$value',
    GearSlot.boots => 'Tốc độ +$value',
  };
  static String chooseGear(GearSlot slot) => 'Chọn ${gearSlot(slot)}';
  static String gearLevel(int level) => '+$level';
  static String enhanced(int level) => 'cường hóa +$level';
  static String wornCount(int count) => 'Đang mặc $count/4 món';
  static String gearFor(String name) => '$name đang mặc';
  static String gearDiff(int diff) => diff >= 0 ? '(+$diff)' : '($diff)';
  static const wear = 'Mặc';
  static const wearing = 'Đang mặc';
  static const swapGear = 'Đổi';
  static const takeOff = 'Cởi';
  static const enhance = 'Cường Hóa';
  static const enhanceMax = 'Đã cường hóa tối đa';
  static const wearBest = 'Mặc Nhanh Đồ Tốt Nhất';
  static const wearNothing = 'Chưa mặc món nào';
  static const wearBestAlready = 'Đang mặc đồ tốt nhất rồi.';
  static const noGearForSlot = 'Chưa có món nào cho ô này.';
  static const gearSource = 'Trang bị rơi từ rương khi qua ải và treo máy.';
  static const bootsNote = 'Giày không tăng tốc độ khi cường hóa.';
  static String goldCost(String gold) => '$gold vàng';

  // Nạp
  static const storeMailTitle = 'Quà chưa nhận';
  static const storeMailText =
      'Mùa hoặc tháng vừa đổi. Quà chúa công chưa nhận được gửi lại ở đây.';

  // Treo máy
  static const idle = 'Treo Máy';
  static const idleBanner = 'Treo máy';
  static String idleCapacity(int hours, String label) =>
      'Tích tối đa $hours giờ · đang ở ải $label';
  static String idleRate(String gold, String exp) =>
      'Mỗi phút $gold vàng, $exp kinh nghiệm.';
  static const idleFull = 'Kho đã đầy, nhận để tích tiếp.';
  static const idleEmpty = 'Chờ một phút nữa là có quà.';
  static const factionRules = 'Khắc Phe';
  static const factionRulesIntro = 'Đánh phe bị khắc: +25% sát thương';
  static const sameFactionTitle = 'Cùng phe trong đội';
  static const sameFactionRows = [
    ('3 tướng cùng phe', '+10%'),
    ('3 cùng phe, 2 cùng phe khác', '+15%'),
    ('4 tướng cùng phe', '+20%'),
    ('5 tướng cùng phe', '+25%'),
  ];
  static const factionCycle = 'Ngụy → Thục → Ngô → Ngụy';
  static const factionPair = 'Thần và Ma khắc nhau';
  static const attackAndHealth = 'Công và Máu';
  static const skill = 'Kỹ Năng';
  static const ultimate = 'Ultimate · cần 100 nộ';
  static const passive = 'Nội tại';
  static const basicAttack = 'Đánh Thường';
  static const levelUp = 'Lên Cấp';
  static const levelUpDisc = 'Lên\nCấp';
  static const breakthroughDisc = 'Đột\nPhá';
  static const levelOne = 'Lên 1 Cấp';
  static String levelGoal(int level) => 'Lên Cấp $level';
  static String newLevelCap(int level) => 'Đột phá xong, trần cấp $level';
  static const levelFive = 'Lên 5 Cấp';
  static const nextLevelCost = 'Cần cho cấp kế tiếp';
  static const goBreakthrough = 'Đột Phá';
  static const maxLevelReached = 'Đã tới cấp cao nhất hiện có.';
  static const notOwned = 'chưa có';
  static const noHeroes = 'Chưa có tướng phe này.';
  static String ownedCount(int owned, int total) => 'Đã có $owned / $total';
  static String levelOf(int level, int cap) => 'Cấp $level / $cap';
  static String unlockedAt(int breakthrough) => 'Đột phá $breakthrough';
  static String heroKind(String faction, String role) => '$faction · $role';
  static String levelCapReached(int level) =>
      'Đã chạm trần cấp $level. Đột phá để lên tiếp.';

  // Chiêu mộ
  static const recruit = 'Chiêu Mộ';
  static const recruitRates = 'Tỉ Lệ';
  static const recruitRatesTitle = 'Tỉ Lệ Chiêu Mộ';
  static const recruitPremium = 'Cao Cấp';
  static const recruitFocus = 'Tâm Điểm';
  static const recruitResult = 'Kết Quả';
  static const recruitOne = 'Rút 1 Lần';
  static const recruitTen = 'Rút 10 Lần';
  static const recruitFree = 'Miễn phí hôm nay';
  static const recruitFlipAll = 'Mở Hết';
  static const recruitTapToFlip = 'Chạm để lật';
  static const recruitCard = 'Thẻ chưa lật';
  static const recruitDuplicates = 'Tướng trùng dùng để tăng bậc';
  static const recruitSameOdds = 'Các tướng cùng bậc có tỉ lệ bằng nhau.';
  static const recruitTenOdds = 'Rút 10 lần có ít nhất 1 tướng R trở lên.';
  static const recruitMilestone = 'Thưởng Chiêu Mộ';
  static const seeRates = 'Xem Tỉ Lệ';
  static const done = 'Xong';
  static String recruitOrders(int count) => '$count lệnh';
  static String recruitMilestoneIcon(int draws, int target) =>
      'Mốc $draws/$target';
  static String recruitMilestoneHint(int draws, int target) =>
      'Rút đủ $target lượt thì nhận quà. Đang có $draws.';
  static String recruitPity(int left) =>
      'Chắc chắn có tướng SSR trong $left lượt nữa';
  static String recruitPityRule(int pity, int left) =>
      'Mỗi $pity lượt chắc chắn có 1 tướng SSR. Bạn còn $left lượt.';
  static String recruitGot(String name) => 'Có $name';
  static String rarityCount(int count) => '$count tướng.';
  static String andOthers(String names) => '$names và các tướng khác';
  static String daysLeft(int days) => 'Còn $days ngày';
  static String percent(String value) => '$value%';
  static String recruitFocusRule(String rate, String share, String name) =>
      'SSR $rate%, trong đó $share% là $name.';
  static String recruitFocusSure(String name) =>
      'SSR kế tiếp chắc chắn là $name.';
  static String recruitFocusMiss(String name) =>
      'Nếu trượt, SSR kế tiếp chắc chắn là $name.';

  // Túi đồ
  static const bag = 'Túi Đồ';
  static const bagTabs = ['Tất cả', 'Vật phẩm', 'Mảnh', 'Trang bị'];
  static const bagEmpty = 'Chưa có món nào ở đây.';
  static const bagPick = 'Chạm một món để xem.';
  static const use = 'Sử Dụng';
  static const useItem = 'Dùng Vật Phẩm';
  static const sell = 'Bán';
  static const sellGear = 'Bán Đồ';
  static const sellPick = 'Chọn đồ thừa';
  static const sellRule =
      'Đồ đang mặc và đồ phẩm Tím trở lên không hiện ở đây.';
  static const sellNothing = 'Không có đồ thừa để bán.';
  static const pickAll = 'Chọn hết';
  static const pickNone = 'Bỏ chọn';
  static const merge = 'Ghép';
  static const find = 'Tìm';
  static const got = 'Nhận Được';
  static const keep = 'Cất Vào Túi';
  static const pickSsr = 'Chọn Tướng SSR';
  static const pickSsrHint =
      'Mảnh tự chọn đổi thành mảnh của tướng này, vừa đủ để ghép.';
  static const sourceLabel = 'Nơi kiếm: ';
  static const more = 'thêm';
  static const less = 'bớt';
  static String sellCount(int count) => 'Đã chọn $count món';
  static String shardCount(int count, int need) => '$count/$need mảnh';
  static String mergeDone(String name, {required bool isNew}) =>
      isNew ? '$name về đội!' : 'Thêm một $name trùng, dùng để tăng sao.';
  static String useAll(int count) => 'Dùng hết $count cái';
  static String openChests(int count) => 'Mở $count Rương';
  static String openMore(int count) => 'Mở Tiếp $count';
  static String itemText(ItemKind kind, {int gearChance = 0}) => switch (kind) {
    ItemKind.stageChest =>
      'Mở ra vàng, kinh nghiệm, nguyên liệu và $gearChance% có trang bị.',
    ItemKind.gearChest => 'Mở ra chắc chắn có một món trang bị.',
    ItemKind.blueprint => 'Dùng để rèn trang bị ở Lò Rèn.',
    ItemKind.ssrShard => 'Đổi thành mảnh của một tướng SSR tùy chọn.',
  };
  static String itemSource(ItemKind kind) => switch (kind) {
    ItemKind.stageChest => 'qua ải, treo máy.',
    ItemKind.gearChest => 'qua ải thứ 5 và ải trùm mỗi chương.',
    ItemKind.blueprint => 'mở rương.',
    ItemKind.ssrShard => 'trùm Khó và Ác Mộng, thưởng Chiêu Mộ.',
  };
  static String resourceText(GameResource resource) => switch (resource) {
    GameResource.gold => 'Dùng để lên cấp, cường hóa và rèn đồ.',
    GameResource.jade => 'Tiền quý, dùng ở Cửa Hàng.',
    GameResource.exp => 'Dùng để lên cấp cho tướng.',
    GameResource.breakthroughPill => 'Dùng để đột phá khi tướng chạm trần cấp.',
    GameResource.recruitOrder => 'Mỗi lệnh rút được một tướng.',
    GameResource.ember => 'Dùng để đột phá và rèn trang bị.',
    GameResource.merit => 'Dùng ở Đổi Quân Công trong Thí Luyện.',
  };
  static String resourceSource(GameResource resource) => switch (resource) {
    GameResource.gold || GameResource.exp => 'qua ải, treo máy, mở rương.',
    GameResource.jade => 'qua ải, thưởng tiến độ.',
    GameResource.breakthroughPill => 'qua ải, treo máy, mở rương.',
    GameResource.recruitOrder => 'qua ải, thưởng tiến độ.',
    GameResource.ember => 'qua ải số chẵn, mở rương.',
    GameResource.merit => 'qua các chặng Vượt Quan.',
  };
  static String shardOf(String name) => 'Mảnh $name';
  static String item(ItemKind kind) => switch (kind) {
    ItemKind.stageChest => 'Rương ải',
    ItemKind.gearChest => 'Rương trang bị',
    ItemKind.blueprint => 'Bản vẽ',
    ItemKind.ssrShard => 'Mảnh SSR tự chọn',
  };

  // Thiếu đồ
  static String notEnough(String name) => 'Thiếu $name';
  static String needAndHave(String need, String have) =>
      'Cần $need, đang có $have';
  static String stillMissing(String amount) => 'Còn thiếu $amount';
  static const whereToGet = 'Kiếm ở đâu';
  static const sourceStage = 'Đánh ải';
  static const sourceStageHint = 'Mỗi ải mới đều có thưởng';
  static const sourceShop = 'Cửa hàng';
  static const sourceShopHint = 'Đổi bằng ngọc';
  static const sourceSell = 'Bán đồ thừa';
  static const sourceSellHint = 'Đổi trang bị thừa lấy vàng';
  static const sourceMilestones = 'Thưởng tiến độ';
  static const sourceMilestonesHint = 'Nhận khi qua các ải mốc';

  // Trận đấu
  static const damageDealt = 'Sát thương gây ra';
  static const getStronger = 'Làm việc này rồi đánh lại';
  static const tipRecruit = 'Chiêu mộ thêm tướng';
  static String tipRecruitHint(int orders) => 'Bạn có $orders lệnh chưa dùng';
  static const tipChests = 'Mở rương';
  static String tipChestsHint(int chests) =>
      'Còn $chests rương, có thể ra trang bị';
  static const tipStars = 'Tăng bậc tướng';
  static String tipStarsHint(String hero) => '$hero thêm được một sao';
  static const tipMilestones = 'Thưởng tiến độ';
  static const tipMilestonesHint = 'Có quà qua ải chưa nhận';
  static const tipBreakthrough = 'Đột phá';
  static const tipGear = 'Mặc đồ tốt hơn';
  static const tipTrain = 'Bồi dưỡng tướng';
  static String tipTrainHint(String hero) => '$hero đủ đồ để lên cấp';
  static const tipSwap = 'Đổi người ra trận';
  static String tipSwapHint(String hero) => '$hero mạnh hơn mà đang ngồi ngoài';
  static const tipFormation = 'Đổi trận hình';
  static const tipFormationHint = 'Tướng Thủ nên đứng hàng trước';
  static String enemyHealthLeft(int percent) => 'Địch còn $percent% máu';
  static const battleNextFight = 'Trận Kế';
  static String battleSummary(String title, int rounds) =>
      '$title · $rounds vòng';
  static String battleHeld(String title, int rounds) =>
      '$title · trụ được $rounds vòng';
  static const battle = 'Chiến';
  static const battleSkip = 'Bỏ Qua';
  static const battleWin = 'Thắng Lợi';
  static const battleLose = 'Thất Bại';
  static const battleAgain = 'Đánh Lại';
  static const battleLeave = 'Về Bản Đồ';
  static const battleDodge = 'Né';
  static const battleStunned = 'Choáng';
  static const battleFull = 'Đủ nộ';
  static const battleBasic = 'Đánh thường';
  static const battleSkipFilm = 'Chạm để bỏ qua';
  static const battleNext = 'Sắp đánh';
  static const battleLoadError = 'Không mở được trận. Bấm để thử lại.';
  static String battleSpeed(int speed) => 'Tốc độ x$speed';
  static String battleRound(int round, int max) => 'Vòng $round/$max';
  static String battleRage(int rage) => 'Nộ $rage';
  static String battleNotice(String notice) => switch (notice) {
    'shield' => 'Dựng khiên',
    'broken' => 'Vỡ khiên',
    _ => 'Nổi giận',
  };
  static String battleStatus(String status) => switch (status) {
    'stunned' => battleStunned,
    'burning' => 'Bỏng',
    'attackUp' => 'Tăng công',
    'attackDown' => 'Giảm công',
    'defenseUp' => 'Tăng thủ',
    'defenseDown' => 'Giảm thủ',
    _ => status,
  };

  // Thanh dưới
  static const tabCity = 'Thành Chính';
  static const tabCamp = 'Trú Địa';
  static const tabBag = 'Túi Đồ';
  static const tabHeroes = 'Võ Tướng';
  static const tabCampaign = 'Chinh Chiến';

  static String resource(GameResource resource) => switch (resource) {
    GameResource.gold => 'Vàng',
    GameResource.jade => 'Ngọc',
    GameResource.exp => 'Kinh nghiệm',
    GameResource.breakthroughPill => 'Đột phá đan',
    GameResource.recruitOrder => 'Lệnh chiêu mộ',
    GameResource.ember => 'Tinh hỏa',
    GameResource.merit => 'Quân công',
  };

  static String faction(Faction faction) => switch (faction) {
    Faction.wei => 'Ngụy',
    Faction.shu => 'Thục',
    Faction.wu => 'Ngô',
    Faction.divine => 'Thần',
    Faction.demon => 'Ma',
  };

  static String role(HeroRole role) => switch (role) {
    HeroRole.attacker => 'Công',
    HeroRole.guardian => 'Thủ',
    HeroRole.strategist => 'Mưu',
    HeroRole.support => 'Trợ',
  };

  static String rarity(Rarity rarity) => rarity.name.toUpperCase();

  // Leo Tháp.
  static const tower = 'Leo Tháp';
  static const towerHighest = 'Cao nhất';
  static const leaveTower = 'Về Tháp';
  static const towerDone = 'Đã lên tới đỉnh tháp';
  static const towerNoFloor = 'Chưa qua\ntầng nào';
  static const noTurnsLeft = 'Hôm nay hết lượt rồi, mai quay lại nhé.';
  static String towerFloor(int floor) => 'Tầng $floor';
  static String towerGuard(int floor, String name) => 'Tầng $floor: $name';
  static String towerEnemy(int percent, String power) =>
      'Địch +$percent% máu, công · lực chiến $power';
  static String towerSweep(int highest) =>
      highest == 1 ? 'Quét Tầng 1' : 'Quét Tầng 1-$highest';
  static String towerChest(int floor) => 'Tầng $floor tặng\nRương trang bị';
  static String turnsLeft(int left, int total) => 'Còn $left/$total lượt';

  // Thí Luyện và Trùm Mỗi Ngày.
  static String unlockAt(String label) => 'Qua ải $label để mở';
  static const dailyBoss = 'Trùm Mỗi Ngày';
  static String bossToday(String name, String rule) => 'Hôm nay: $name. $rule';
  static const enterFight = 'Vào Đánh';

  // Đồ Giám
  static const codex = 'Đồ Giám';
  static const bonds = 'Duyên Tướng';
  static const bond = 'Duyên';
  static String codexCollection(int owned, int total) =>
      'Sưu Tập $owned/$total';
  static const codexHint = 'Đủ 5, 8, 12 tướng một phe thì cả đội mạnh thêm.';
  static const codexNoBoost = 'chưa cộng gì';
  static const codexSkills = 'Xem Chiêu';
  static const wholeTeam = 'Cả đội';
  static String heroesOfRole(HeroRole role) => 'Tướng ${AppStrings.role(role)}';
  static String boost(int stat, int percent) =>
      '+$percent% ${const ['công', 'máu', 'thủ'][stat]}';
  static String factionCount(String faction, int owned, int total) =>
      '$faction: $owned/$total tướng';
  static String factionNext(int count, String faction, String boost) =>
      'Đủ $count tướng $faction: cả đội $boost';
  static const factionDone = 'Đã đủ cả phe.';
  static String bondCount(int active, int total) =>
      'Đang có $active/$total duyên';
  static const bondHint =
      'Có đủ tướng là bật, không cần đưa vào trận. Cả nhóm cùng lên sao thì '
      'duyên lên cấp.';
  static String bondMissing(int count) => 'Thiếu $count';
  static String bondLevel(int level) => 'Cấp $level · đang bật';
  static String bondNext(int stars) => 'Cả nhóm $stars sao: cấp kế';
  static String storyOf(String name) => 'Chuyện của $name';
  static const notMet = 'Chưa Gặp';
  static String howToMeet(Rarity rarity) => switch (rarity) {
    Rarity.ssr =>
      'Chiêu mộ ở Điểm Tướng Đài, 50 lượt chắc chắn có một tướng SSR. '
          'Hoặc ghép mảnh trong Túi Đồ.',
    Rarity.sr ||
    Rarity.r => 'Chiêu mộ ở Điểm Tướng Đài, hoặc ghép mảnh trong Túi Đồ.',
    Rarity.n => 'Chiêu mộ ở Điểm Tướng Đài, gặp rất thường.',
  };
  static const firstMeetGift = 'Quà lần đầu gặp';
  static String gotJade(int jade) => 'Nhận $jade ngọc';

  // Tửu Lâu
  static const need = 'Cần';
  static String needHeroes(int count) => '$count tướng';
  static String needsAmong(List<String> needs) =>
      'có ${needs.map((it) => '1 $it').join(', ')}';
  static String ofFaction(Faction faction) =>
      'người ${AppStrings.faction(faction)}';
  static String hours(int hours) => '$hours giờ';
  static String groupsOut(int out, int limit) => 'Đang đi $out/$limit nhóm';
  static String newJobsIn(String time) => 'Việc mới sau $time';
  static String nextGroup(int hall) =>
      'Đại Sảnh cấp $hall: thêm một nhóm đi cùng lúc.';
  static const groupsFull = 'Các nhóm đều đang đi. Đợi một nhóm về đã.';
  static const oldJob = 'Việc cũ';
  static const noJobsLeft = 'Hết việc hôm nay. Ngày mai có việc mới.';
  static const dispatchHint =
      'Tướng đi làm việc vẫn ra trận được. Xong việc thì chờ nhận, không hết '
      'hạn.';
  static String timeLeft(String time) => 'Còn $time';
  static const sendCrew = 'Cử Đi';
  static const pickCrew = 'Chọn Tướng';
  static const quickPick = 'Chọn Nhanh';
  static const crewFull = 'Đủ người rồi. Bỏ bớt một tướng đã.';
  static const crewMissing = 'Chưa đủ tướng rảnh cho việc này.';
  static const jobGone = 'Việc này không còn nữa.';
  static String crewSent(int hours) => 'Đã lên đường, $hours giờ nữa về.';
  static String unitedOn(int percent) => 'Cả nhóm cùng phe: thêm $percent% quà';
  static String unitedHint(int percent) =>
      'Chọn cả nhóm cùng phe thì thêm $percent% quà.';
  static const heroBusy = 'Tướng này đang đi làm việc khác.';
  static const away = 'Đang đi';
  static const chosen = 'Chọn';
  static String chosenCount(int count, int total) => 'Đã chọn $count/$total';

  // Tàn Cục
  static const puzzles = 'Tàn Cục';
  static const puzzleCardText = 'Game cho sẵn tướng. Xếp đúng chỗ là thắng.';
  static String puzzleStatus(int solved, int total, int stars) =>
      'Đã giải $solved/$total · $stars sao';
  static const puzzleEnter = 'Giải Thế';
  static String puzzleBook(int number) => 'Quyển $number';
  static String puzzleTitle(int number, String name) => 'Thế $number: $name';
  static String puzzleClosed(int number) => 'Thế $number, chưa mở';
  static String puzzleLocked(int open) =>
      'Giải thêm một thế phía trước đã. Lúc nào cũng có $open thế để chọn.';
  static String starsOutOf(int stars, int total) => '$stars/$total sao';
  static const puzzleGifts = 'Quà theo sao';
  static const puzzleGiftsDone = 'Đã nhận hết quà.';
  static String enoughStars(int stars) => 'Đủ $stars sao';
  static String starsMissing(int stars) => 'Còn $stars';
  static String puzzleGoal(int rounds) =>
      'Đủ 3 sao: thắng trong $rounds vòng, không ai gục.';
  static const puzzleEnemy = 'Địch';
  static String puzzleEnemyAt(String name, int slot) =>
      'Địch $name, ${AppStrings.slot(slot)}';
  static String puzzleOwnSide(int level) => 'Đội của bạn, cấp $level';
  static String puzzleEnemySide(int level) => 'Địch cấp $level, chạm để xem';
  static const puzzleHow =
      'Chọn một tướng rồi chọn chỗ đứng. Đòn thường tìm địch cùng dãy ngang '
      'trước. Cùng cách xếp thì luôn ra cùng kết quả.';
  static const puzzlePickSlot = 'Chọn ô để đổi chỗ.';
  static const puzzleHint = 'Gợi Ý';
  static String puzzleHintLocked(int losses) =>
      'Thua thêm $losses lần nữa thì mở gợi ý.';
  static const puzzleHintReady = 'Gợi ý đã mở, xem ở màn xếp chỗ.';
  static const puzzleSolved = 'Giải Được';
  static const puzzleFailed = 'Chưa Giải Được';
  static const puzzleAgain = 'Xếp Lại';
  static const puzzleNext = 'Thế Kế';
  static const starWin = 'Thắng trận';
  static String starFast(int rounds) => 'Thắng trong $rounds vòng';
  static const starUnhurt = 'Không ai gục';
  static const goalMet = 'Đạt';
  static const goalMetBefore = 'Đã có';
  static const goalMissed = 'Chưa';
  static const _laneNames = ['trên', 'giữa', 'dưới'];
  static String hintFront(String hero) =>
      '$hero đứng hàng trước, sát vạch giữa.';
  static String hintNotFront(String hero) => 'Đừng để $hero đứng hàng trước.';
  static String hintBack(String hero) => '$hero đứng hàng sau cùng.';
  static String hintNotBack(String hero) => 'Đừng để $hero đứng hàng sau cùng.';
  static String hintLane(String hero, int lane) =>
      '$hero đứng dãy ${_laneNames[lane]}.';
  static String hintFacing(String hero, String enemy) =>
      'Xếp $hero cùng dãy với $enemy.';
  static String hintNotFacing(String hero, String enemy) =>
      'Đừng xếp $hero cùng dãy với $enemy.';
  static String hintCounter(String hero, String enemy) =>
      '$hero khắc $enemy. Xếp hai người cùng dãy.';
  static String hintCountered(String hero, String enemy) =>
      '$enemy khắc $hero. Đừng xếp hai người cùng dãy.';
  static String hintOpener(String hero) => 'Cho $hero mở màn.';
  static String hintOpenerAmong(String one, String other) =>
      'Người mở màn là $one hoặc $other.';

  // Vượt Quan
  static const pass = 'Vượt Quan';
  static const passHint = 'Chọn đường, giữ máu qua từng trận, nhặt bùa lợi.';
  static String passTitle(int pass, String name) => 'Quan $pass: $name';
  static String passStatus(int pass, int total, String left) =>
      'Quan $pass/$total · còn $left';
  static const passStart = 'Lên Đường';
  static const passEnter = 'Vào Xem';
  static const passGo = 'Đi Tiếp';
  static const passNew = 'Chuyến mới đang chờ';
  static const passRulesText =
      'Có 3 quan, mỗi quan 6 chặng. Máu giữ nguyên qua từng trận, tướng gục '
      'thì nghỉ. Thắng trận được chọn bùa dùng tới hết chuyến.';
  static String passNext(String left) => 'Chuyến mới sau $left';
  static const passPick = 'Chọn chặng kế tiếp trên bản đồ.';
  static const passBuffWaiting = 'Còn một bùa chưa chọn';
  static const passSeeEnd = 'Xem Kết Quả';
  static const passFinished = 'Chuyến này đã xong';
  static const passAbandon = 'Bỏ Chuyến';
  static const passAbandonAsk =
      'Chuyến này dừng tại đây. Quà của các chặng đã qua vẫn là của bạn.';
  static const passKeep = 'Đi Tiếp';
  static const passChangeTeam = 'Đổi Đội';
  static const passResting = 'Nghỉ';
  static const passGuest = 'Mượn';
  static String passFallen(String name) => '$name đang nghỉ, chưa ra trận được';
  static const passNoTeam = 'Cả đội đang nghỉ. Hãy đổi đội khác.';
  static const passBuffs = 'Bùa đang có: ';
  static const passBuffsTitle = 'Bùa Đang Có';
  static const passNoBuffs = 'chưa có';
  static String passNode(NodeKind node) => switch (node) {
    NodeKind.battle => 'Trận',
    NodeKind.elite => 'Tinh Binh',
    NodeKind.rest => 'Trạm Nghỉ',
    NodeKind.merchant => 'Thương Nhân',
    NodeKind.event => 'Kỳ Ngộ',
    NodeKind.boss => 'Trùm',
  };
  static String passNodeText(NodeKind node) => switch (node) {
    NodeKind.battle => 'Thắng thì được chọn một bùa.',
    NodeKind.elite => 'Khó hơn trận thường. Thắng thì được bùa hiếm.',
    NodeKind.rest => 'Hồi máu cả đội, hoặc gọi một tướng dậy.',
    NodeKind.merchant => 'Mua đồ bằng quân công.',
    NodeKind.event => 'Có hai lối, chọn một.',
    NodeKind.boss => 'Hạ trùm để qua quan, nhận thêm quà.',
  };
  static const passFight = 'Đánh';
  static const passSkip = 'Lối Tắt';
  static const passLook = 'Vào Xem';
  static String passHeal(int percent) => 'Hồi $percent%';
  static const passRevive = 'Gọi Dậy';
  static const passNobodyFallen = 'Không có ai đang nghỉ';
  static String passReviveWith(int percent) =>
      'Người được gọi có lại $percent% máu.';
  static const passReviveWho = 'Gọi Ai Dậy?';
  static const passChooseBuff = 'Chọn Một Bùa';
  static String passCleared(String name) =>
      'Đã qua $name. Quà trùm đã vào túi:';
  static const passBuffLasts = 'Có tác dụng tới hết chuyến';
  static String passRerolls(int left) => 'Đổi 3 bùa khác: còn $left lần';
  static const passTakeBuff = 'Nhận Bùa';
  static String passTier(int tier) => const ['Thường', 'Hiếm', 'Quý'][tier];
  static String passBuffLevel(String name, int level) =>
      '$name\u00A0${const ['I', 'II', 'III'][level - 1]}';
  static const passMerchantText =
      'Hàng ít mà tốt. Mỗi món chỉ có một, mua xong thì đi tiếp.';
  static const passLeaveMerchant = 'Đi Tiếp';
  static const passNoMerit = 'Chưa đủ quân công';
  static String effectPay(int merit) => 'trả $merit quân công';
  static const effectSkip = 'bỏ qua một trận thường';
  static String effectHurt(int percent) => 'đội ra trận mất $percent% máu';
  static String effectHeal(int percent) => 'hồi $percent% máu cả đội';
  static String effectRevive(int percent) =>
      'gọi một tướng dậy với $percent% máu';
  static String effectBuff(String tier) => 'chọn một bùa ${tier.toLowerCase()}';
  static String effectMerit(int merit) => 'thêm $merit quân công';
  static const effectReroll = 'thêm một lượt đổi bùa';
  static const passEnd = 'Hết Chuyến';
  static const passAllDone = 'Qua Cả Ba Quan';
  static const passReached = 'Đi tới';
  static const passWins = 'Trận thắng';
  static const passBuffCount = 'Bùa đã nhặt';
  static const passOldBest = 'Kỷ lục cũ';
  static const passNoStep = 'Chưa qua chặng nào';
  static String passStep(int pass, int step) => 'Quan $pass, chặng $step';
  static const passRewards = 'Thưởng chuyến này';
  static String passEndNote(String left) =>
      'Đã vào túi. Chuyến mới mở sau $left, tướng đã gục được hồi đầy.';
  static const passShop = 'Đổi Quân Công';
  static const passShopShort = 'Đổi Quà';
  static const passShopNote =
      'Lượt đổi làm mới vào thứ Hai. Quân công không mất khi sang tuần.';
  static String passOfferLeft(int left, int limit) =>
      'tuần này còn $left/$limit';
  static const passOfferIdle = 'Quân nhu 2 giờ';
  static String daysHours(Duration left) => left.inHours >= 24
      ? '${left.inDays} ngày ${left.inHours % 24} giờ'
      : left.inHours >= 1
      ? '${left.inHours} giờ'
      : '${left.inMinutes + 1} phút';
  static const weekdays = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];
  static const bossBestToday = 'Điểm cao nhất hôm nay';
  static const bossRecord = 'Kỷ lục của bạn';
  static const bossNoRecord = 'Chưa đánh lần nào';
  static String bossTier(int tier, int total) => 'Mốc $tier/$total';
  static String bossNextTier(int tier, String damage) => 'Mốc $tier: $damage';
  static String bossTierGift(int tier) => 'Quà mốc $tier';
  static const bossGiftHint = 'nhận ngay khi đạt';
  static const bossAllTiers = 'Đã nhận hết quà hôm nay';
  static const bossPractice = 'Đánh Nháp';
  static const bossScore = 'Tính Điểm';
  static const bossOtherDay = 'Hôm nay chỉ đánh nháp được trùm này';
  static const bossNoTurns = 'Hết lượt tính điểm, vẫn đánh nháp được.';
  static const opener = 'Mở màn: ';
  static const openerHint = ', vào trận đủ 100 nộ';
  static const chooseOpener = 'Ai mở màn?';
  static const arrangeTeam = 'Xếp Đội';
  static const newRecord = 'Kỷ Lục Mới';
  static const bossDone = 'Hết Trận';
  static const totalDamage = 'Tổng sát thương';
  static String previousBest(String damage) => 'Kỷ lục cũ $damage';
  static const topDamage = 'Ai đánh nhiều nhất';
  static String reachedTier(int tier) => 'Lên mốc $tier';
  static String damageToTier(String damage, int tier) =>
      'Còn thiếu $damage để tới mốc $tier.';
  static const practiceNote = 'Đánh nháp nên không tính điểm, không có quà.';
  static const sameTier = 'Chưa lên mốc mới';
  static const topTier = 'Đã lên mốc cao nhất.';
  static const rearrange = 'Xếp Lại Đội';

  // Võ Đài.
  static const arenaTabs = ['Đối thủ', 'Xếp hạng', 'Thưởng mùa'];
  static const arenaTeam = 'Xếp Đội';
  static const arenaShuffle = 'Đổi Đối Thủ';
  static const arenaRule =
      'Đối thủ do máy điều khiển.\nThắng người trên thì đổi hạng.';
  static const arenaPrizeRule =
      'Hết mùa thì thưởng gửi vào thư.\nCần đấu ít nhất một trận.';
  static const arenaPrizeTitle = 'Thưởng Võ Đài';
  static const leaveArena = 'Về Võ Đài';
  static const fight = 'Đấu';
  static const arenaOthers = 'Còn lại';
  static String arenaPrizeText(int rank) =>
      'Mùa vừa rồi Chúa công đứng hạng $rank. Mùa mới đã mở.';
  static String arenaRank(int rank) => 'Hạng $rank';
  static String arenaRanks(int from, int to) =>
      from == to ? 'Hạng $from' : 'Hạng $from-$to';
  static String arenaTurns(int left, int total) =>
      'Còn $left/$total lượt hôm nay';
  static String arenaDays(int days) =>
      days == 1 ? 'Mùa này hết vào nửa đêm' : 'Mùa này còn $days ngày';
  static String arenaYou(String name) => '$name (bạn)';

  /// Danh xưng của đối thủ máy, cố ý không giống tên người thật.
  static const arenaNames = [
    'Tiểu Bá Vương',
    'Lão Tướng',
    'Bạch Mã',
    'Giang Đông Hổ',
    'Áo Vải',
    'Đại Đô Đốc',
    'Quỷ Tài',
    'Ngọa Long',
    'Phượng Sồ',
    'Lạc Thần',
    'Thiết Kỵ',
    'Mãnh Hổ',
    'Hắc Phong',
    'Thanh Long',
    'Chu Tước',
    'Huyền Vũ',
    'Bạch Hổ',
    'Song Đao',
    'Trường Mâu',
    'Cung Thần',
    'Phi Tướng',
    'Hoành Đao',
    'Ngân Thương',
    'Kim Giáp',
    'Thủy Quân',
    'Sơn Tặc Vương',
    'Độc Hành',
    'Túy Tướng',
    'Mưu Sĩ Áo Trắng',
    'Tiểu Tốt',
    'Vệ Binh Già',
    'Trấn Quan',
    'Trống Trận',
    'Kỵ Sĩ Đêm',
    'Lửa Xích Bích',
    'Gió Đông',
    'Mây Ngũ Trượng',
    'Sóng Trường Giang',
    'Đá Hổ Lao',
    'Kiếm Cổ',
    'Mặt Sắt',
    'Râu Dài',
    'Mắt Ưng',
    'Chân Mây',
    'Tay Sấm',
    'Người Giữ Cầu',
    'Lính Tiên Phong',
    'Đầu Bếp Trại',
    'Ngựa Đỏ',
  ];

  // Thư.
  static const mailbox = 'Hộp Thư';
  static const mail = 'Thư';
  static const mailTabs = ['Tất cả', 'Quà', 'Thông báo'];
  static const mailEmpty = 'Không có thư nào.';
  static const mailRead = 'Đọc Thư';
  static const mailSender = 'Ban quân nhu';
  static const mailGift = 'Quà kèm';
  static const mailClaim = 'Nhận Quà';
  static const mailClaimAll = 'Nhận Tất Cả';
  static const mailClear = 'Xóa Đã Đọc';
  static String mailClaimed(int count) => 'Đã nhận quà từ $count thư';
  static String mailKeep(int days) =>
      'Thư đã đọc giữ $days ngày. Thư còn quà không tự mất.';
  static String daysAgo(int days) => switch (days) {
    <= 0 => 'Hôm nay',
    1 => 'Hôm qua',
    _ => '$days ngày',
  };

  // Trú Địa.
  static const campTavern = 'Tửu Lâu';
  static const campPitch = 'Đầu Hồ Đình';
  static const campFishing = 'Câu Cá';
  static const build = 'Nâng Cấp';
  static const firstBuildNow = 'Lần đầu xong ngay';
  static const buildingMax = 'Đã đạt cấp cao nhất';
  static const campCap = 'Trần công trình';
  static const goldPerMinute = 'Vàng mỗi phút';
  static const expPerMinute = 'Kinh nghiệm mỗi phút';
  static const forgeQuality = 'Rèn được tới';
  static const shopDiscount = 'Bớt giá';
  static const goToStages = 'Tới Bản Đồ';
  static const barracksExp = 'Kinh nghiệm tướng';
  static const collect = 'Thu';
  static String building(String name) => switch (name) {
    'hall' => 'Đại Sảnh',
    'barracks' => 'Luyện Binh Trường',
    'forge' => 'Lò Rèn',
    _ => 'Cửa Hàng',
  };
  static String buildingHint(String name) => switch (name) {
    'hall' => 'Cấp Đại Sảnh là trần cấp của mọi công trình khác, và tăng vàng treo máy.',
    'forge' => 'Lò cao cấp thì rèn được trang bị phẩm cao hơn.',
    _ => 'Cửa Hàng càng cao cấp thì mọi món càng rẻ.',
  };
  static String needStage(String label) => 'Qua ải $label';
  static String levelUpTo(int level) => 'Lên cấp $level';
  static String goToPlace(String place) => 'Tới $place';
  static String perMinute(String amount) => '$amount/phút';
  static String perMinuteLong(String amount) => '$amount mỗi phút';
  static String barracksFullIn(String time) => 'Đầy sau $time';
  static String builderBusy(String place) => 'Thợ đang ở $place';
  static String buildingLeft(String time) => 'Xong sau $time';
  static String buildingDone(String place, int level) =>
      '$place đã lên cấp $level';
  static String needBuilding(String place, int level, int? now) =>
      now == null ? '$place cấp $level' : '$place cấp $level (đang cấp $now)';
  static String duration(Duration time) =>
      time.inMinutes < 60 ? '${time.inMinutes} phút' : '${time.inHours} giờ';

  // Lò Rèn.
  static const forge = 'Rèn';
  static const forgeUpgrade = 'Nâng Lò';
  static const forgeHint = 'Rèn xong cất vào Túi Đồ, mặc ở màn Trang Bị.';
  static const needBlueprints =
      'Thiếu bản vẽ. Mua ở Cửa Hàng hoặc mở Rương trang bị.';
  static String forged(String name) => 'Rèn xong $name, đã cất vào túi';
  static String forgeLocked(String quality, int need, int now) =>
      '$quality cần lò cấp $need. Lò đang cấp $now.';

  // Cửa Hàng.
  static const shopTabs = ['Thường', 'Ngọc', 'Mảnh tướng'];
  static const shopOnce = 'Mỗi món mua 1 lần';
  static const sold = 'Đã mua';
  static String shopRefresh(String time) => 'Hàng mới sau $time';
  static String bought(String name, String quantity) =>
      quantity.isEmpty ? 'Đã mua $name' : 'Đã mua $name x$quantity';

  // Nhiệm Vụ.
  static const quests = 'Nhiệm Vụ';
  static const questTabs = ['Hằng ngày', 'Hằng tuần', 'Cốt truyện'];
  static const dailyPoints = 'Điểm hoạt động hôm nay';
  static const weeklyPoints = 'Điểm hoạt động tuần này';
  static const questGo = 'Đi Tới';
  static const storyDone = 'Đã xong hết mục tiêu của 10 chương';
  static String storyPoints(int chapter) => 'Tiến độ chương $chapter';
  static String points(int points) => '+$points điểm';
  static String gotPoints(int points) => 'Nhận $points điểm hoạt động';
  static String questChest(int points) => 'Rương mốc $points';
  static String questChestAt(int points) =>
      'Đủ $points điểm thì mở được rương này.';
  static String task(Activity activity, int need) => switch (activity) {
    Activity.battle => 'Đánh $need trận ải',
    Activity.idleClaim => 'Nhận kho treo máy $need lần',
    Activity.heroLevel => 'Lên cấp tướng $need lần',
    Activity.recruit => 'Chiêu mộ $need lần',
    Activity.tower => 'Leo tháp $need lượt',
    Activity.arena => 'Đấu võ đài $need trận',
    Activity.forge => 'Rèn $need món',
    Activity.video => 'Xem $need video, điểm cộng thêm',
    Activity.enhance => 'Cường hóa trang bị $need lần',
    _ => throw ArgumentError.value(activity),
  };
  static String goalGear(int count) => 'Mặc $count món trang bị';
  static String goalBreakthrough(int count) => 'Đột phá $count lần';
  static String goalHeroes(int count) => 'Có $count tướng';
  static String goalTower(int floor) => 'Leo tới tầng $floor';
  static String goalBuilding(String place, int level) =>
      'Nâng $place lên cấp $level';

  // Phúc Lợi
  static const welfare = 'Phúc Lợi';
  static const signIn = 'Điểm Danh';
  static const login = 'Đăng Nhập';
  static const online = 'Online';
  static const signInDays = 'Điểm Danh 30 Ngày';
  static const signedToday = 'Đã xong';
  static const loginGifts = 'Quà Đăng Nhập';
  static const loginHint = 'Đăng nhập đủ 8 ngày, không cần liền nhau.';
  static const loginTomorrow = 'Mai quay lại nhận tiếp';
  static const today = 'Hôm nay';
  static const playedToday = 'Hôm nay đã chơi';
  static const openChest = 'Mở';
  static const onlineHint =
      'Chỉ tính lúc đang mở game. Rương chưa nhận sẽ gửi vào thư lúc nửa đêm.';
  static const onlineMailTitle = 'Rương online chưa nhận';
  static const onlineMailText =
      'Hôm trước chúa công chưa kịp mở mấy rương này. Quà gửi kèm trong thư.';
  static String signedDays(int days) => 'Đã điểm danh $days ngày';
  static String signBonus(int days) => 'Đủ $days ngày thì nhận thêm:';
  static String signBonusGot(int days) =>
      'Điểm danh đủ $days ngày, có thêm quà lớn.';
  static String day(int day) => 'Ngày $day';
  static String loginClaim(int day) => 'Nhận Quà Ngày $day';
  static String loginPrize(String name) => 'Tặng\n$name';
  static String minutes(int minutes) => '$minutes phút';
  static String playMinutes(int minutes) => 'Chơi $minutes phút';
  static String minutesLeft(int minutes) => 'còn $minutes phút';

  // Quà Video
  static const video = 'Video';
  static const watchVideo = 'Xem Video';
  static const videoGifts = 'Quà Video';
  static const videoHow = 'Tự bấm xem, xem hết thì nhận quà.';
  static String videosLeft(int left) => 'Hôm nay còn $left lượt';
  static const videoGold = 'Túi vàng';
  static const videoOrder = 'Lệnh chiêu mộ';
  static const videoIdle = 'Kho treo máy';
  static const videoJade = 'Ngọc';
  static String amountOf(String amount, String name) => '$amount $name';
  static String addHours(int hours) => 'Thêm $hours giờ';
  static String videoAmount(String amount, int left) => '$amount · còn $left';
  static const noTurns = 'Hết lượt';
  static const videoLoading = 'Đang tải';
  static const videoFinePrint =
      'Phần thưởng chỉ dùng trong game. Không xem cũng không mất gì.';
  static const adPrivacy = 'Quyền riêng tư quảng cáo';
  static const later = 'Để Sau';
  static const tryAgain = 'Thử Lại';
  static const noVideo = 'Chưa Có Video';
  static const videoFailed = 'Không tải được video';
  static const videoFailedHint =
      'Kiểm tra mạng rồi thử lại. Lượt xem hôm nay vẫn còn nguyên.';
  static const sourceVideo = 'Quà video';
  static const sourceVideoHint = 'Xem video nhận vàng, ngọc, lệnh';

  // Cá Nhân
  static const personal = 'Cá Nhân';
  static const showcase = 'Đội Trưng Bày';
  static const changeFace = 'Đổi Ảnh';
  static const nameAndFace = 'Tên Và Ảnh';
  static const displayName = 'Tên hiển thị';
  static const faceFromHeroes = 'Ảnh đại diện, lấy từ tướng đã có';
  static const lordLevel = 'Cấp';
  static const stageRow = 'Ải';
  static const heroCount = 'Tướng';
  static const noStage = 'Chưa qua ải nào';
  static String lordExp(String now, String need, int level) =>
      '$now / $need lên cấp $level';
  static const lordLevelUp = 'Chúa Công Lên Cấp';
  static const lordLevelHint = 'Cấp chúa công tăng khi qua ải và làm nhiệm vụ.';
  static const levelUpGifts = 'Quà lên cấp';

  // Cài Đặt, Sao Lưu
  static const settings = 'Cài Đặt';
  static const soundSetting = 'Tiếng động';
  static const soundHint = 'Tiếng chém, tiếng nút';
  static const musicSetting = 'Nhạc nền';
  static const musicHint = 'Nhạc trong thành và khi đánh trận';
  static const vibrationSetting = 'Rung';
  static const vibrationHint = 'Rung khi trúng đòn mạnh';
  static const filmSetting = 'Phim ultimate';
  static const filmHint = 'Tắt thì vào thẳng pha đánh';
  static const backupRow = 'Sao lưu, khôi phục';
  static const backupRowHint = 'Chép tiến trình ra ngoài để không mất';
  static const privacy = 'Quyền riêng tư';
  static const privacyHint = 'Dữ liệu của chúa công nằm ở đâu';
  static const privacyText =
      'Tiến trình chỉ nằm trên máy này. Game không có tài khoản, không có máy '
      'chủ và không gửi dữ liệu chơi đi đâu.\n\nKhi vào Quà Video, game tải '
      'quảng cáo của Google AdMob, và Google có thể nhận thông tin về thiết '
      'bị. Không vào đó thì game không dùng mạng.\n\nXóa app thì tiến trình mất '
      'theo, nên hãy chép mã sao lưu nếu muốn giữ.';
  static const licenses = 'Giấy phép';
  static const licensesHint = 'Phông chữ và phần mềm dùng trong game';
  static const startOver = 'Chơi lại từ đầu';
  static const startOverHint = 'Xóa hết tiến trình trên máy này';
  static const open = 'Mở';
  static const see = 'Xem';
  static const erase = 'Xóa';
  static const keepIt = 'Giữ Lại';
  static const understood = 'Đã Rõ';
  static const eraseTitle = 'Xóa Tiến Trình';
  static String eraseText(int heroes) =>
      '$heroes tướng và mọi đồ đạc sẽ mất. Không lấy lại được nếu chưa sao '
      'lưu.';
  static const version = 'Phiên bản 0.3.0';
  static const backup = 'Sao Lưu';
  static const backupSave = 'Lưu tiến trình';
  static const backupSaveText =
      'Game chơi không cần mạng nên tiến trình chỉ nằm trên máy này. Chép mã '
      'sao lưu rồi dán vào ghi chú hoặc tin nhắn để cất.';
  static const lastBackup = 'Lần chép gần nhất';
  static const neverBackedUp = 'Chưa lần nào';
  static const copyCode = 'Chép Mã';
  static const codeCopied = 'Đã chép mã. Dán vào ghi chú để cất nhé.';
  static const restore = 'Khôi phục';
  static const restoreText = 'Chép mã đã cất rồi bấm Dán Mã để xem trước.';
  static const pasteCode = 'Dán Mã';
  static const wrongCode = 'Không đọc được mã này. Chép lại cả đoạn thử xem.';
  static const onDevice = 'Trên máy';
  static const inCode = 'Trong mã';
  static const restoreWarning = 'Khôi phục sẽ thay hết tiến trình trên máy.';
  static const restoreButton = 'Khôi Phục';
  static const restored = 'Đã khôi phục tiến trình.';
  static String heroesOwned(int count) => '$count tướng';

  // Cốt Truyện
  static const story = 'Cốt Truyện';
  static const read = 'Đọc';
  static const notOpenYet = 'Chưa mở';
  static String chapter(int chapter) => 'Chương $chapter';
  static String endingAfter(String stage) => 'Qua ải $stage để đọc đoạn kết.';
  static String beforeBattle(String title) => '$title · trước trận';
  static const nextLine = 'Câu tiếp theo';
  static const enterBattle = 'Vào Trận';
  static const enterChapter = 'Vào Chương';
  static const chapterEnd = 'Kết Chương';
  static String chapterDone(int chapter) => 'Hết Chương $chapter';
  static const chapterReward = 'Thưởng qua chương';
  static const backToMap = 'Về Bản Đồ';
  static String chapterOpened(int chapter, String name) =>
      'Đã mở Chương $chapter: $name';
  static String idleRaised(String from, String to) =>
      'Treo máy: $from lên $to vàng mỗi phút';
  static const allChaptersDone =
      'Đã đi hết hai mươi chương. Còn mức Khó và Ác Mộng đang chờ.';

  // Cẩm Nang
  static const guide = 'Cẩm Nang';
  static const guideStuckHint = 'Xem cách qua ải đang kẹt';
  static const collapse = 'Thu lại';
  static const showMe = 'Chỉ Tôi Làm';
  static const doNow = 'Nên làm bây giờ';
  static String opensAfter(String stage) => 'Qua ải $stage';
  static const adviceIdle =
      'Kho treo máy sắp đầy. Vào nhận vàng và kinh nghiệm.';
  static String adviceBreakthrough(String hero) => '$hero đủ đồ để đột phá.';
  static String adviceGear(String hero) => '$hero có món đồ tốt hơn để mặc.';
  static const adviceRecruit = 'Có đủ 10 lệnh, chiêu mộ thêm tướng nhé.';
  static String adviceTrain(String hero, String stage) =>
      '$hero đủ đồ để lên cấp. Nâng xong hãy đánh ải $stage.';
  static String adviceFight(String stage) => 'Đội đã sẵn sàng đánh ải $stage.';
  static const adviceTower = 'Đã qua hết ải đang mở. Leo Tháp lấy thêm đồ nhé.';
}
