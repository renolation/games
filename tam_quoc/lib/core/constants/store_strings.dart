import '../utils/formatters.dart';

/// Chữ của các màn nạp, tách khỏi `AppStrings` vì chỉ hiện khi cửa hàng bật.
abstract final class StoreStrings {
  static const store = 'Nạp';
  static const tabs = ['Ngọc', 'Thẻ', 'Gói', 'Quỹ', 'Lệnh', 'VIP'];
  static const testNote = 'Mua thử, không trừ tiền';
  static const claim = 'Nhận';
  static const claimed = 'Đã nhận';
  static const owned = 'Đã mua';
  static const soldOut = 'Hết lượt';
  static const notYet = 'Chưa tới';
  static const later = 'Để Sau';
  static const cancel = 'Hủy';
  static const ok = 'Xong';

  static String price(int dong) => '${formatThousands(dong)}đ';
  static String jade(int amount) => '${formatThousands(amount)} ngọc';

  // Ngọc
  static const firstDouble = 'Lần đầu x2';
  static String bonusJade(int amount) =>
      'tặng thêm ${formatThousands(amount)} ngọc';
  static String incomeTag(int hours) => '+$hours giờ';
  static String incomeTitle(String pack) => 'Gói $pack';
  static String incomeLine(int hours, int days) =>
      'Mỗi ngày tặng thu nhập bằng $hours giờ treo máy, trong $days ngày';
  static String incomeBoth(int hours, String pack) =>
      'Có cả Thẻ Tháng và gói $pack: cộng dồn thành $hours giờ mỗi ngày';
  static const incomeAgain = 'Mua lại thì nối thêm ngày, không nhân đôi';
  static const incomeNote =
      'Gồm vàng, kinh nghiệm, đột phá đan, tính theo thu nhập lúc nhận. Quên mở '
      'game thì quà ngày đó vẫn còn.';
  static const jadeRule = '1.000đ được 1 điểm VIP. Ngọc chỉ dùng trong game.';

  // Thẻ
  static const monthCard = 'Thẻ Tháng';
  static const lifeCard = 'Thẻ Trọn Đời';
  static List<String> monthLines(int now, int daily, int days, int hours) => [
    'Nhận ngay $now ngọc',
    '$daily ngọc mỗi ngày, trong $days ngày',
    'Kho treo máy thêm $hours giờ',
  ];
  static List<String> lifeLines(int daily, int turns) => [
    '$daily ngọc mỗi ngày, mãi mãi',
    'Nhận quà video mà không cần xem',
    'Thêm $turns lượt leo tháp mỗi ngày',
  ];
  static const monthNote =
      'Mua một lần, không tự gia hạn. Quên mở game thì quà ngày đó vẫn còn. '
      'Thu nhập treo máy gồm vàng, kinh nghiệm, đột phá đan, tính theo lúc nhận.';
  static const lifeNote =
      'Mua một lần. Đổi máy thì vào Cài Đặt, bấm Khôi phục.';
  static String daysLeft(int days) => 'Còn $days ngày';
  static String claimJade(int amount) => 'Nhận $amount ngọc';
  static String claimDays(int days) =>
      days == 1 ? 'Nhận Quà Hôm Nay' : 'Nhận Quà $days Ngày';
  static const claimedToday = 'Hôm nay đã nhận';

  // Gói
  static const freeGift = 'Quà Miễn Phí';
  static const oncePerDay = '1 lần mỗi ngày';
  static String dailyLeft(int left, int limit) => 'Hôm nay còn $left/$limit';
  static String weeklyLeft(int left, int limit) => 'Tuần này còn $left/$limit';
  static String offerLeft(String time) => 'Còn $time';
  static const packRule =
      'Gói ngày đổi lúc 0 giờ, gói tuần đổi sáng thứ Hai. Gói phá ải mở khi hạ '
      'trùm x-15 và còn trong 48 giờ.';
  static const recruitRates = 'Tỉ lệ chiêu mộ';
  static const monthTotal = 'Tích Nạp';

  // Quỹ
  static const fund = 'Quỹ Trưởng Thành';
  static String fundLine(int total) =>
      'Qua ải tới đâu lấy tới đó. Tổng cộng ${formatThousands(total)} ngọc.';
  static String clearedStage(String label) => 'Qua ải $label';
  static const buyFund = 'Mua quỹ để nhận';
  static const claimAll = 'Nhận Hết';

  // Chiến Lệnh
  static const pass = 'Chiến Lệnh';
  static String passPoints(int days, int points, int need) =>
      'Còn $days ngày · $points/$need điểm';
  static const passMax = 'Đã đủ cấp của mùa này';
  static const passFree = 'Miễn phí';
  static const passPaid = 'Chiến Lệnh Vàng';
  static const passRule =
      'Lên cấp bằng nhiệm vụ ngày.\nMua muộn vẫn nhận bù đủ.';
  static String passLate(int days, int level) =>
      'Mùa này chỉ còn $days ngày, làm đủ nhiệm vụ thì tới khoảng cấp $level. '
      'Mùa mới phải mua lại.';
  static String openFor(String price) => 'Mở $price';

  // VIP
  static String vip(int level) => 'VIP $level';
  static const noVip = 'Chưa có VIP';
  static String points(int now, int? next) => next == null
      ? '${formatThousands(now)} điểm'
      : '${formatThousands(now)}/${formatThousands(next)} điểm';
  static String pointsTo(int left, int level) =>
      'Còn ${formatThousands(left)} điểm lên VIP $level';
  static const vipMax = 'Đã đạt cấp cao nhất';
  static String vipPack(int level) => 'Gói quà VIP $level';
  static String vipNeed(int points) => 'Cần ${formatThousands(points)} điểm';
  static const vipPerks = 'Quyền ở cấp này';
  static const vipKeeps = 'Giữ mọi quyền của các cấp trước.';
  static String vipFree(int points) =>
      'Không nạp vẫn lên VIP: tối đa $points điểm mỗi ngày từ nhiệm vụ và '
      'video.';
  static String vipDays(int days) => 'Không nạp: khoảng $days ngày nữa';
  static const earnPoints = 'Kiếm Điểm';
  static String perkFreeGift(int times) => 'Quà miễn phí mỗi ngày nhân $times';
  static String perkIdle(int hours) => 'Kho treo máy thêm $hours giờ';
  static String perkTower(int turns) => 'Thêm $turns lượt leo tháp mỗi ngày';
  static String perkArena(int turns) => 'Thêm $turns lượt võ đài mỗi ngày';
  static String perkGold(int percent) => 'Vàng treo máy +$percent%';
  static String perkExp(int percent) => 'Kinh nghiệm treo máy +$percent%';
  static const perkSr = 'Mỗi tuần chọn 1 tướng SR';
  static const perkSsr = 'Chọn 1 tướng SSR bất kỳ, một lần';
  static const chooseSr = 'Chọn Tướng SR';
  static const chooseSsr = 'Chọn Tướng SSR';
  static const chooseHint = 'Tướng đã có thì thành một bản trùng.';
  static const chooseOwned = 'Đã có';
  static const chooseYes = 'Chọn';
  static const chooseAgain = 'Chọn Lại';
  static String chooseSure(
    String name, {
    required bool isSsr,
    required bool isOwned,
  }) =>
      'Nhận $name${isOwned ? ' thành một bản trùng' : ''}? '
      '${isSsr ? 'Quyền này chỉ dùng được một lần.' : 'Tuần sau mới chọn tiếp được.'}';

  // Nạp lần đầu, tích nạp
  static const firstPay = 'Nạp Lần Đầu';
  static String gift(String hero) => 'Tặng\n$hero';
  static String firstNeed(String price) => 'Nạp đủ $price, tính cộng dồn.';
  static const firstRule =
      'Ngọc nạp vẫn nhận đủ, kèm phần x2 lần đầu. Đạt mức cao thì nhận luôn quà '
      'của các mức dưới.';
  static String firstDay(int day) => day == 0 ? 'Ngay' : 'Ngày ${day + 1}';
  static String payFor(String price) => 'Nạp $price';
  static const reached = 'Đã đủ mức này';
  static const spentMonth = 'Đã nạp tháng này';
  static String moreFor(String price) => 'Thêm $price để tới mốc kế tiếp';
  static const allReached = 'Đã qua mọi mốc của tháng';
  static String milestone(String price) => 'Mốc $price';
  static const monthRule =
      'Tính cả ngọc, thẻ, quỹ và gói. Đếm lại từ ngày 1 mỗi tháng; quà chưa '
      'nhận được gửi vào thư.';

  // Mua
  static const confirmTitle = 'Xác Nhận Mua';
  static const vipRow = 'Điểm VIP';
  static const spentRow = 'Đã chi tháng này';
  static const priceRow = 'Giá';
  static const deviceNote =
      'Ngọc và vật phẩm chỉ nằm trên máy này. Mất máy mà chưa sao lưu thì không '
      'lấy lại được.';
  static const payTest = 'Mua Thử';
  static const tryOffline = 'Thử trường hợp mất mạng';
  static const doneTitle = 'Đã Nhận';
  static const thanks = 'Cảm ơn chúa công';
  static const toFirstPay = 'Quà Lần Đầu';
  static const failTitle = 'Chưa Mua Được';
  static const failLead = 'Giao dịch chưa xong';
  static const failText =
      'Chúa công chưa nhận quà của lần mua này. Nếu tài khoản đã trừ tiền, bấm '
      'Kiểm Tra Lại: cửa hàng xác nhận xong thì quà tự vào túi.';
  static const recheck = 'Kiểm Tra Lại';
  static const nothingWaiting = 'Không có giao dịch nào chờ trao quà.';
  static const lateGift = 'Lần mua trước đã xong, quà đã vào túi.';
  static const waitingText = 'Lần mua trước của gói này chưa xong.';

  // Mời gói phá ải
  static String cleared(int chapter) => 'Vừa Qua Ải $chapter-15';
  static const offerText =
      'Mua được 1 lần. Bỏ qua cũng không sao: gói vẫn nằm trong mục Gói cho tới '
      'khi hết giờ.';

  // Giới hạn, cài đặt
  static const limits = 'Giới Hạn Chi Tiêu';
  static const limitsHint = 'Mức tối đa mỗi tháng, năm sinh';
  static const limitsText =
      'Tự đặt mức chi tối đa mỗi tháng. Chạm mức thì nút mua tắt tới ngày 1.';
  static const noLimit = 'Không giới hạn';
  static const birthYear = 'Năm sinh của người chơi';
  static const yearHint = 'Giữ nút để đổi 10 năm.';
  static const olderYear = 'Lùi năm sinh';
  static const newerYear = 'Tăng năm sinh';
  static String minorNote(String price) =>
      'Dưới 18 tuổi: tối đa $price mỗi tháng và cần bố mẹ đồng ý.';
  static const adultNote = 'Từ 18 tuổi: tự chọn mức ở trên.';
  static const save = 'Lưu';
  static const saved = 'Đã lưu giới hạn.';
  static String overLimit(String limit, String spent) =>
      'Mức chi tối đa mỗi tháng là $limit, tháng này đã chi $spent. '
      'Mua gói này thì vượt mức.';
  static String unknownAge(String limit) =>
      'Chưa khai năm sinh thì mỗi tháng chỉ mua được tối đa $limit. '
      'Khai một lần là xong.';
  static const changeLimit = 'Xem Giới Hạn';
  static const declareAge = 'Khai Năm Sinh';
  static const doubled = 'Lần đầu mua gói này: nhân đôi ngọc';
  static const restore = 'Khôi phục gói đã mua';
  static const restoreHint = 'Thẻ Trọn Đời, Quỹ Trưởng Thành';
  static const restoreButton = 'Khôi phục';
  static String restored(int count) => count == 0
      ? 'Không có gói nào cần khôi phục.'
      : 'Đã khôi phục $count gói.';
  static const eraseTests = 'Xóa giao dịch thử';
  static const eraseTestsHint = 'Chỉ có ở bản thử';
  static const eraseTestsText =
      'Xóa mọi lần mua thử. VIP, thẻ, quỹ trở về như chưa mua.\n\nNgọc, vật '
      'phẩm, tướng, trang bị nhận từ mua thử bị lấy lại nếu còn trong túi. Phần '
      'đã tiêu, tướng đã nuôi hoặc đang ra trận thì giữ nguyên.';
  static const erased = 'Đã xóa giao dịch thử.';

  // Cẩm Nang
  static const guideTitle = 'Nạp và VIP';
  static const guideText =
      'Không cần nạp vẫn chơi hết mọi ải. Nạp chỉ giúp đi nhanh hơn. Điểm VIP '
      'cũng có miễn phí mỗi ngày từ nhiệm vụ và video. Cài Đặt có giới hạn chi '
      'mỗi tháng.';
}
