/// Số ngày tính theo lịch địa phương, dùng để so ngày mà bỏ qua giờ phút.
///
/// Chuẩn hóa về nửa đêm UTC của chính ngày đó rồi đếm số ngày từ mốc 1970, nên
/// không bị lệch do đổi giờ mùa (DST). Hai thời điểm cùng một ngày lịch cho cùng
/// một số; ngày kế tiếp luôn lớn hơn đúng 1.
int epochDay(DateTime time) => DateTime.utc(
  time.year,
  time.month,
  time.day,
).difference(DateTime.utc(1970)).inDays;
