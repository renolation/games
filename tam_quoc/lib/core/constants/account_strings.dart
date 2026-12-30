/// Câu chữ của tài khoản và server.
abstract final class AccountStrings {
  static const account = 'Tài Khoản';
  static const accountHint = 'Mã người chơi, đồng bộ, đổi server';

  // Đăng nhập
  static const playNow = 'Chơi Ngay';
  static const enterGame = 'Vào Chơi';
  static const connecting = 'Đang Nối...';
  static const changeServer = 'Đổi server';
  static const playNowHint = 'Không cần đăng ký.';
  static String welcomeBack(String name) => 'Chào mừng $name trở lại';

  // Server
  static const chooseServer = 'Chọn Server';
  static const yourCharacters = 'Nhân vật của bạn';
  static const allServers = 'Tất cả server';
  static const enterServer = 'Vào Server';
  static const fresh = 'Mới mở';
  static const open = 'Ổn định';
  static const busy = 'Đông';
  static const down = 'Bảo trì';
  static String downUntil(String time) => 'Bảo trì tới $time';
  static String character(String name, int level, String stage) =>
      '$name · cấp $level · $stage';
  static String stage(String label) => 'ải $label';
  static const noStage = 'chưa qua ải nào';
  static String continueAt(String code) => 'Chơi tiếp ở $code';
  static String startAt(String code) => 'Nhân vật mới ở $code';
  static String lastPlayed(String time) => 'Lần chơi gần nhất: $time.';
  static const startHint =
      'Mỗi server là một nhân vật riêng, tiến trình không dùng chung.';
  static const downHint =
      'Server đang bảo trì. Nhân vật đã có trên máy vẫn chơi được, chỉ chưa '
      'đồng bộ.';

  // Tài khoản
  static String playerCode(String code) => 'Mã người chơi: $code';
  static const noCode = 'Có mã người chơi sau lần nối mạng đầu tiên';
  static const copy = 'Chép';
  static const codeCopied = 'Đã chép mã người chơi.';
  static const syncRow = 'Đồng bộ lên server';
  static const sync = 'Đồng Bộ';
  static const neverSynced = 'Chưa đồng bộ lần nào';
  static String lastSync(String time) => 'Lần cuối: $time';
  static const synced = 'Đã đồng bộ.';
  static const switchServer = 'Đổi Server';
  static const signOut = 'Đăng Xuất';
  static const deleteAccount = 'Xóa tài khoản';
  static const keptRow = 'Bản đã cất';
  static const takeBack = 'Lấy Lại';
  static const takenBack = 'Đã lấy lại. Bản đang chơi được cất thay vào đó.';
  static const guestHint =
      'Tài khoản này chỉ nằm trên máy này. Xóa app hoặc mất máy là mất tài '
      'khoản.';

  static const signOutTitle = 'Đăng Xuất';
  static const signOutText =
      'Tài khoản này chỉ vào lại được trên máy này, bằng nút Vào Chơi. '
      'Xóa app hoặc mất máy thì không lấy lại được.';
  static const stay = 'Ở Lại';

  static const deleteTitle = 'Xóa Tài Khoản';
  static const deleteText =
      'Mọi nhân vật ở tất cả server, cùng ngọc và gói đã mua, sẽ bị xóa khỏi '
      'máy và server.';
  static const deleteNext = 'Tiếp Tục';
  static const deleteSureTitle = 'Xóa Hẳn?';
  static String deleteSure(String name) =>
      'Không lấy lại được "$name" sau khi xóa.';
  static const deleteNow = 'Xóa Hẳn';
  static const deleted = 'Đã xóa tài khoản.';

  // Hai bản tiến độ
  static const clashTitle = 'Hai Bản Tiến Độ';
  static const clashText =
      'Máy này và server đang khác nhau. Chọn bản muốn chơi tiếp.';
  static const onDevice = 'Trên máy này';
  static const onServer = 'Trên server';
  static const useThis = 'Dùng Bản Này';
  static const deviceKept = 'Bản trên máy được cất 30 ngày, lấy lại được.';
  static const serverKept = 'Bản trên server được cất 30 ngày, lấy lại được.';
  static String levelAndStage(int level, String stage) => 'Cấp $level · $stage';
  static String heroes(int count) => '$count tướng';
  static const clashDone = 'Đã dùng bản bạn chọn.';

  // Lỗi
  static const offline = 'Không nối được server. Kiểm tra mạng rồi thử lại.';
  static const maintenance = 'Server đang bảo trì, thử lại sau.';
  static const appTooOld =
      'Bản trên server do bản game mới hơn tạo ra. Hãy cập nhật game.';
  static const playingOffline =
      'Chưa nối được server. Tiến trình sẽ đồng bộ sau.';

  // Giờ
  static const justNow = 'vừa xong';
  static String minutesAgo(int minutes) => '$minutes phút trước';
  static String today(String time) => 'hôm nay $time';
  static String yesterday(String time) => 'hôm qua $time';
  static String daysAgo(int days) => '$days ngày trước';

  // Chỉ có khi bật server giả
  static const tests = 'Thử server';
  static const testsTitle = 'Server Giả';
  static const testsText = 'Chỉ có trong bản thử. Không dùng mạng.';
  static const newUser = 'Tạo Mới';
  static const useUser = 'Đổi Sang';
  static const usingUser = 'Đang dùng';
  static const unnamedUser = 'Chưa có nhân vật';
  static const testOffline = 'Mất mạng';
  static String testDown(String code) => 'Bảo trì $code';
  static const testExpire = 'Hết phiên đăng nhập';
  static const testExpireHint = 'Game tự đăng nhập lại ở lần gọi sau';
  static const testElsewhere = 'Máy khác vừa chơi tiếp';
  static const testElsewhereHint =
      'Chơi thêm ở đây rồi Đồng Bộ để thấy hai bản';
  static const testDo = 'Đổi';
  static const testOn = 'Đang bật';
  static const testOff = 'Đang tắt';
  static const testDone = 'Xong.';
  static const testNeedsSync = 'Đồng bộ một lần rồi thử lại.';
}
