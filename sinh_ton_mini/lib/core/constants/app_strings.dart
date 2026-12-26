/// Toàn bộ chữ hiển thị cho người chơi.
abstract final class AppStrings {
  static const appName = 'Sinh tồn mini';

  // Trang chủ
  static const homeTitle = 'SINH TỒN MINI';
  static const play = 'CHƠI';
  static const permanentUpgrades = 'NÂNG CẤP VĨNH VIỄN';
  static const permanentHp = 'Máu +10';
  static const permanentDamage = 'Sát thương +4%';
  static const settings = 'Cài đặt';
  static String homeSummary(int level, String best, String coins) =>
      'Level $level · Kỷ lục $best · $coins xu';
  static String permanentLevel(int level, int max, int? cost) =>
      cost == null ? 'Cấp $level/$max · Tối đa' : 'Cấp $level/$max · $cost xu';

  // Chọn bản đồ
  static const mapsTitle = 'CHỌN BẢN ĐỒ';
  static const nextPickCharacter = 'Tiếp: chọn nhân vật';
  static const _mapNames = [
    'Đồng Lúa',
    'Vườn Sầu Riêng',
    'Phố Cổ Tan Tầm',
    'Vịnh Đảo Đá',
    'Rừng Chằn Tinh',
  ];
  static String mapName(int index) => _mapNames[index];
  static String mapCaption(int number) => 'Bản đồ $number · 10 màn';
  static String mapLockedHint(int number) => 'Hạ trùm bản đồ $number để mở';
  static String resumeRun(int level) => 'Tiếp tục màn $level';
  static String resumeRunSubtitle(String mapName) => 'Chơi tiếp · $mapName';
  static const mapUnlockedTitle = 'MỞ BẢN ĐỒ MỚI';
  static String mapUnlocked(String name) => 'Đã mở: $name';

  // Chọn nhân vật
  static const charactersTitle = 'CHỌN NHÂN VẬT';
  static const nextPickWeapon = 'Tiếp: chọn vũ khí';
  static String playToUnlock(int level) =>
      'Level $level · Chơi nhiều để mở thêm nhân vật';
  static String allCharactersUnlocked(int level) =>
      'Level $level · Đã mở hết nhân vật';
  static String playerLevel(int level) => 'Level $level';
  static String unlocksAtLevel(int level) => 'Mở ở Level $level';
  static String skinName(String id) => _skins[id]!.name;
  static String skinStrength(String id) => _skins[id]!.plus;
  static String skinWeakness(String id) => _skins[id]!.minus;
  static const _skins = {
    'chicken': (
      name: 'Gà Chọi',
      plus: '+10 máu tối đa',
      minus: 'Không có điểm yếu',
    ),
    'ninja_cat': (
      name: 'Mèo Cậu Ấm',
      plus: '+15% tốc độ chạy',
      minus: '−15 máu tối đa',
    ),
    'robot': (
      name: 'Robot Bíp Giao Hàng',
      plus: '+4 giáp',
      minus: '−10% tốc độ chạy',
    ),
    'witch': (
      name: 'Mina Áo Dài',
      plus: '+25% sát thương vũ khí Phép',
      minus: '−15% sát thương vũ khí khác',
    ),
    'astronaut': (
      name: 'Bo Trung Thu',
      plus: '+40% tầm hút ngọc',
      minus: '−10% sát thương',
    ),
    'fire_fox': (
      name: 'Cáo Chín Đuôi',
      plus: '+15% sát thương',
      minus: '−3 giáp',
    ),
    'penguin': (
      name: 'Pông Bán Phở',
      plus: 'Quái chậm hơn 8%',
      minus: '−10% tốc độ bắn',
    ),
    'toxic_frog': (
      name: 'Bụp Đầm Sen',
      plus: 'Hồi 1 máu mỗi 3 giây',
      minus: '−20 máu tối đa',
    ),
    'knight': (
      name: 'Tí Tre Ngà',
      plus: '+30% sát thương vũ khí Chém',
      minus: '−20% tầm bắn',
    ),
    'thunder_bunny': (
      name: 'Thỏ Trống Hội',
      plus: '+12% chí mạng',
      minus: '−15 máu tối đa',
    ),
  };

  // Chọn vũ khí đầu
  static const firstWeaponTitle = 'VŨ KHÍ ĐẦU TIÊN';
  static String firstWeaponNote(int slots) =>
      'Tự bắn. Mang được tối đa $slots món.';
  static String damageAndInterval(String damage, String seconds) =>
      'Sát thương $damage · $seconds s';

  // Đang chơi
  static const pauseTooltip = 'Tạm dừng';
  static String hudHp(int hp, int maxHp) => 'Máu $hp/$maxHp';
  static String waveOf(int wave, int total) => 'Đợt $wave / $total';
  static const _bossNames = [
    'Vua Ốc Bươu',
    'Vua Sầu Riêng',
    'Xe Buýt Số 0',
    'Thuồng Luồng',
    'Chằn Tinh',
  ];
  static String bossName(int mapIndex) => _bossNames[mapIndex];
  static String bossNameUpper(int mapIndex) =>
      _bossNames[mapIndex].toUpperCase();
  static String gems(int amount) => '$amount ngọc';

  // Chỉ số
  static String statName(String id) => _stats[id]!;
  static const _stats = {
    'maxHp': 'Máu tối đa',
    'regen': 'Hồi máu',
    'armor': 'Giáp',
    'dodge': 'Né đòn',
    'lifesteal': 'Hút máu',
    'damage': 'Sát thương',
    'fireRate': 'Tốc độ bắn',
    'crit': 'Chí mạng',
    'range': 'Tầm bắn',
    'moveSpeed': 'Tốc độ chạy',
    'magnet': 'Tầm hút ngọc',
    'gems': 'Ngọc nhận',
  };
  static String tier(int index) => 'Bậc ${tierNumerals[index]}';
  static const tierNumerals = ['I', 'II', 'III', 'IV'];

  // Video có thưởng
  static const videoLoading = 'Đang tải video';
  static const unlimitedVideos = 'Không giới hạn số lần';

  // Lên cấp
  static const watchToReroll = 'Xem video: đổi 4 lựa chọn';
  static const rerollNote = 'Mỗi video đổi cả 4 thẻ một lần';
  static String rerollsWatched(int count) => 'Đã xem $count video ở lượt này';
  static String levelUp(int level) => 'LÊN CẤP $level';
  static const levelUpBurst = 'LÊN CẤP!';
  static String picksLeft(int wave, int picks) =>
      'Hết đợt $wave · Còn $picks lượt chọn';

  // Vũ khí và đồ
  static String weaponName(String id) => _weapons[id]!.name;
  static String weaponInfo(String id) => _weapons[id]!.info;
  static String weaponTrait(String id) => _weapons[id]!.trait;
  static const _weapons = {
    'pistol': (
      name: 'Súng lục',
      info: 'Bắn thẳng, đều tay',
      trait: 'Bắn thẳng',
    ),
    'shotgun': (
      name: 'Súng hoa cải',
      info: '4 viên xòe rộng, tầm gần',
      trait: 'Tầm gần',
    ),
    'crossbow': (
      name: 'Nỏ tre',
      info: 'Mũi tên xuyên 2 quái',
      trait: 'Xuyên 2 quái',
    ),
    'dart': (
      name: 'Phi tiêu',
      info: 'Nhanh, sát thương nhỏ',
      trait: 'Bắn rất nhanh',
    ),
    'lightningStaff': (
      name: 'Gậy sét',
      info: 'Sét nhảy sang 2 quái',
      trait: 'Nhảy 2 quái',
    ),
    'woodenSword': (
      name: 'Kiếm gỗ',
      info: 'Quét ngang, đẩy lùi',
      trait: 'Đẩy lùi quái',
    ),
  };
  static String weaponGroup(String id) => _groups[id]!;
  static const _groups = {
    'gun': 'Súng',
    'thrown': 'Ném',
    'magic': 'Phép',
    'melee': 'Chém',
  };
  static String itemName(String id) => _items[id]!;
  static const _items = {
    'bread': 'Bánh mì',
    'chili': 'Ớt hiểm',
    'flipFlops': 'Dép lào',
    'conicalHat': 'Nón lá',
    'milkCoffee': 'Cà phê sữa',
    'magnet': 'Nam châm',
  };
  static const itemKind = 'Đồ';
  static String withTier(String kind, int tier) =>
      '$kind · ${AppStrings.tier(tier)}';
  static String nameWithTier(String name, int tier) =>
      '$name bậc ${tierNumerals[tier]}';

  // Cửa hàng
  static const shopTitle = 'CỬA HÀNG';
  static const bought = 'Đã mua';
  static const hold = 'Giữ món này';
  static const release = 'Bỏ giữ món này';
  static const reroll = 'Đổi';
  static const freeReroll = 'Đổi miễn phí';
  static const freeRerollNote = 'Xem video, không giới hạn';
  static const oddsLink = 'Tỉ lệ ra món';
  static const upgradeOddsLink = 'Có thể nhận được gì?';
  static const statsLink = 'Chỉ số và đồ';
  static const merge = 'Ghép';
  static const emptySlot = 'Trống';
  static String gainGems(int amount) => 'Nhận $amount ngọc';
  static String weaponCount(int count, int max) => 'Vũ khí $count/$max';
  static String enterWave(int wave) => 'Vào đợt $wave';
  static String damageLine(String damage) => '$damage sát thương';
  static const shopHint = 'Bấm vũ khí để ghép, giữ lâu để bán';
  static const slotsFull = 'Đã đủ 6 vũ khí. Ghép hoặc bán bớt trước';
  static const held = 'Đã giữ, đổi hàng không mất món này';
  static const unheld = 'Đã bỏ giữ';
  static const rerolled = 'Đã đổi hàng bằng ngọc';
  static const rerolledFree =
      'Đã đổi hàng bằng video, giá đổi bằng ngọc giữ nguyên';
  static const cannotAffordReroll = 'Chưa đủ ngọc để đổi';
  static const allHeld = 'Đang giữ cả 4 món nên không đổi được';
  static const cannotSellLast = 'Phải giữ lại ít nhất 1 vũ khí';
  static const notEnoughGems = 'Chưa đủ ngọc để mua';
  static String cannotAfford(int videoGems) =>
      'Chưa đủ ngọc. Xem video để nhận thêm $videoGems ngọc';
  static String boughtItem(String name) => 'Đã mua $name';
  static String boughtAndMerged(String name) => 'Đã mua và ghép $name';
  static String needsMatch(String name) => 'Cần một $name cùng bậc để ghép';
  static String mergedInto(String name) => 'Đã ghép thành $name';
  static String soldFor(String name, int gems) => 'Đã bán $name, +$gems ngọc';
  static String gotGems(int gems) => 'Đã nhận $gems ngọc';

  // Tỉ lệ nhận
  static const oddsTitle = 'TỈ LỆ NHẬN';
  static const upgradesTab = 'Nâng cấp';
  static const shopTab = 'Cửa hàng';
  static const levelColumn = 'Cấp';
  static const waveColumn = 'Đợt';
  static const understood = 'Đã hiểu';
  static String range(int from, int? to) => to == null
      ? '$from trở lên'
      : from == to
      ? '$from'
      : '$from–$to';
  static String guaranteed(String levels) =>
      'Cấp $levels: chắc chắn có ít nhất 1 thẻ từ Bậc II.';
  static String evenUpgrades(int count) => '$count nâng cấp, tỉ lệ ra như nhau';
  static const valuesByTier = 'Giá trị theo Bậc I / II / III / IV';
  static String shopSplit(int weapon) =>
      'Mỗi ô: $weapon% vũ khí, ${100 - weapon}% đồ';
  static const evenShop = 'Cùng nhóm thì tỉ lệ như nhau. Giá ngọc ở Bậc I.';
  static const videoSameOdds = 'Đổi bằng video dùng cùng tỉ lệ này.';
  static const weapons = 'Vũ khí';

  // Chỉ số và đồ
  static const statsTitle = 'CHỈ SỐ VÀ ĐỒ';
  static const setsTitle = 'Bộ vũ khí';
  static const backToShop = 'Quay lại cửa hàng';
  static String carriedItems(int count) => 'Đồ đang mang: $count';
  static String setCount(String group, int count, int max) =>
      '$group $count/$max';
  static String setNext(int needed, String bonus) => 'đủ $needed món: $bonus';
  static String groupDamage(String group) => 'sát thương $group';

  // Tạm dừng
  static const paused = 'TẠM DỪNG';
  static const resume = 'Tiếp tục';
  static const abandonRun = 'Bỏ ván';

  // Hồi sinh
  static const defeated = 'GỤC NGÃ!';
  static const watchToRevive = 'Xem video: hồi sinh';
  static const reviveReward = 'Hồi 50% máu, đẩy lùi quái, xóa đạn';
  static const declineRevive = 'Không, xem kết quả';
  static String diedAtWave(int wave, int total) =>
      'Bạn đang ở đợt $wave / $total';

  // Kết quả
  static const wonTitle = 'CHIẾN THẮNG!';
  static String wonDetail(String bossName) => 'Bạn đã hạ $bossName';
  static const diedTitle = 'GỤC NGÃ';
  static String diedDetail(int wave, int total) =>
      'Bạn dừng ở đợt $wave / $total';
  static const timeUpTitle = 'HẾT GIỜ';
  static String timeUpDetail(String bossName) => '$bossName vẫn còn sống';
  static const abandonedTitle = 'KẾT THÚC';
  static String abandonedDetail(int wave, int total) =>
      'Bạn đã bỏ ván ở đợt $wave / $total';
  static const points = 'điểm';
  static const waveReached = 'Đợt đạt được';
  static String waveCount(int wave, int total) => '$wave / $total';
  static const kills = 'Quái đã hạ';
  static const coinsEarned = 'Xu nhận';
  static const newSkin = 'Mở nhân vật mới';
  static String levelChange(int before, int after) =>
      before == after ? 'Level $after' : 'Lên Level $after';
  static const finalWeapons = 'Vũ khí cuối ván';
  static String watchForCoins(int amount) => 'Xem video: thêm $amount xu';
  static String xpEarned(String xp) => '+$xp XP';
  static const playAgain = 'Chơi lại';
  static const home = 'Trang chủ';

  // Qua màn / Xong map (Phiêu lưu)
  static String levelClearedTitle(int wave) => 'QUA MÀN $wave!';
  static const gemsCollected = 'Ngọc nhặt được';
  static const clearBonus = 'Thưởng qua màn';
  static const gemsLeftBehind = 'Ngọc bỏ lại trên sân';
  static const upgradePicks = 'Lượt chọn nâng cấp';
  static String savedResumeHint(int nextWave) =>
      'Đã lưu. Thoát ra vẫn chơi tiếp được từ màn $nextWave.';
  static const chooseUpgradeCta = 'Chọn nâng cấp';
  static const enterShopCta = 'Vào cửa hàng';
  static String mapClearedTitle(int mapNumber) => 'XONG MAP $mapNumber!';
  static const xpLabel = 'XP';
  static String goToMap(String name) => 'Sang $name';
  static const backToMaps = 'Về Chọn bản đồ';

  // Cài đặt
  static const settingsTitle = 'CÀI ĐẶT';
  static const adPrivacy = 'Quyền riêng tư quảng cáo';
  static const licenses = 'Giấy phép mã nguồn mở';
  static const back = 'Quay lại';
  static String music(bool on) => 'Nhạc: ${_onOff(on)}';
  static String sound(bool on) => 'Âm thanh: ${_onOff(on)}';
  static String vibration(bool on) => 'Rung: ${_onOff(on)}';
  static String damageNumbers(bool on) => 'Số sát thương: ${_onOff(on)}';
  static String _onOff(bool on) => on ? 'Bật' : 'Tắt';

  // Bộ đếm xu dùng chung các màn menu
  static String coinCount(String coins) => '$coins xu';

  // Trang chủ: các thẻ điều hướng
  static const homeDailyCard = 'Nhiệm vụ hôm nay';
  static String homeDailyCardSub(int pending) =>
      pending > 0 ? '$pending phần thưởng đang chờ' : 'Làm nhiệm vụ nhận xu';
  static const homeUpgradesCard = 'Nâng cấp';
  static const homeUpgradesCardSub = 'Mua được 6 loại';
  static String homeStarsCard(int total, int max) => 'Sao bản đồ $total/$max';
  static const homeStarsCardSub = 'Mỗi bản đồ 3 sao';

  // Màn Nhiệm vụ hằng ngày
  static const dailyQuestsTitle = 'NHIỆM VỤ HÔM NAY';
  static String questGroupName(int groupIndex) =>
      const ['Dễ', 'Vừa', 'Khó'][groupIndex];
  static String questReward(int coins) => '+$coins xu';
  static String questProgress(int current, int target) => '$current/$target';
  static const questClaim = 'Nhận';
  static const questClaimed = 'Đã nhận';
  static String questTitle(String id) => _quests[id]!.title;
  static String questGoal(String id, int target) =>
      _quests[id]!.goal.replaceAll('#', '$target');
  static const _quests = {
    'slayer': (title: 'Tàn sát', goal: 'Hạ # quái'),
    'gemHunter': (title: 'Nhặt ngọc', goal: 'Nhặt # ngọc'),
    'wanderer': (title: 'Lữ hành', goal: 'Qua # màn'),
    'shopper': (title: 'Mua sắm', goal: 'Mua # món đồ ở cửa hàng'),
    'smith': (title: 'Thợ rèn', goal: 'Ghép vũ khí # lần'),
    'specialist': (title: 'Chuyên gia', goal: 'Hạ # quái bằng một nhóm vũ khí'),
    'bossHunter': (title: 'Săn trùm', goal: 'Hạ # trùm bản đồ'),
    'survivor': (title: 'Sống sót', goal: 'Qua # màn liền không hồi sinh'),
    'veteran': (title: 'Kỳ cựu', goal: 'Đạt cấp # trong một ván'),
  };

  // Rương ngày
  static const dailyChestTitle = 'Rương ngày';
  static String dailyChestClaim(int coins) => 'Mở rương: $coins xu';
  static String dailyChestVideo(int coins) => 'Xem video: $coins xu';
  static const dailyChestLocked = 'Xong cả ba việc để mở rương';
  static const dailyChestClaimed = 'Đã mở rương hôm nay';
  static String newQuestsIn(String time) => 'Việc mới sau $time';

  // Màn Nâng cấp vĩnh viễn
  static const upgradesTitle = 'NÂNG CẤP VĨNH VIỄN';
  static String upgradeName(String id) => _upgrades[id]!.name;
  static String upgradeEffect(String id) => _upgrades[id]!.effect;
  static const _upgrades = {
    'hp': (name: 'Máu tối đa', effect: '+10 máu mỗi cấp'),
    'damage': (name: 'Sát thương', effect: '+4% mỗi cấp'),
    'speed': (name: 'Tốc độ chạy', effect: '+2% mỗi cấp'),
    'magnet': (name: 'Tầm hút ngọc', effect: '+8% mỗi cấp'),
    'startingGems': (name: 'Ngọc khởi đầu', effect: '+5 ngọc mỗi cấp'),
    'armor': (name: 'Giáp', effect: '+1 giáp mỗi cấp'),
  };
  static String upgradeCostLabel(int cost) => 'Mua · $cost xu';
  static const upgradeMaxed = 'Đã tối đa';

  // Sao bản đồ
  static String starsTotal(int total, int max) => 'Sao $total/$max';
  static String starName(int starIndex) => const [
    'Hạ trùm',
    'Không hồi sinh cả ván',
    'Hạ trùm còn ≥ nửa máu',
  ][starIndex];
  static String starNew(int coins) => 'Sao mới +$coins xu';
  static const starHadBefore = 'Đã có từ trước';
  static const starMissed = 'Chưa đạt';
  static String starCoinsRow(int coins) => '+$coins xu từ sao mới';
}
