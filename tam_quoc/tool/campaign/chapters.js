// Hai mươi chương: tên, trùm, đội địch và tên mười lăm ải. Tên ải tự đặt theo
// cốt truyện; ải thứ mười lăm là trùm.
const chapter = (name, boss, troops, stages) => ({ name, boss, troops, stages });

module.exports = [
  chapter('Đào Viên Kết Nghĩa', 'Giáo Úy', ['Giáo Binh', 'Cung Thủ', 'Phù Thủy', 'Giáo Úy'],
    ['Cổng Làng Bỏ Hoang', 'Giếng Đầu Thôn', 'Đường Vào Vườn Đào', 'Kho Lúa Bị Chiếm', 'Cầu Gỗ Phía Tây', 'Bến Đò Cũ', 'Rừng Tre Sau Thành', 'Dốc Đá Trắng', 'Trước Cổng An Thành', 'Chòi Canh Đêm', 'Bếp Lửa Giữa Sân', 'Ngõ Sau Kho Lương', 'Đàn Gà Mất Trộm', 'Hàng Rào Vườn Đào', 'Giữ Vườn Đào']),
  chapter('Khăn Vàng Nổi Dậy', 'Trương Giác', ['Trương Bảo', 'Trương Lương', 'Giáo Binh', 'Cung Thủ', 'Phù Thủy', 'Giáo Úy'],
    ['Trạm Gác Khăn Vàng', 'Cánh Đồng Lúa Cháy', 'Lò Nước Phép', 'Đồi Cờ Vàng', 'Kho Lương Của Giặc', 'Ngã Ba Bãi Lau', 'Trại Tiền Phong', 'Đàn Tế Gọi Mưa', 'Vòng Vây Đại Trại', 'Làng Theo Khăn Vàng', 'Nồi Cháo Loãng', 'Bùa Dán Trên Cây', 'Lều Trương Bảo', 'Lều Trương Lương', 'Đại Trại Trương Giác']),
  chapter('Loạn Triều Đình', 'Đổng Trác', ['Hoa Hùng', 'Lý Nho', 'Giáo Úy', 'Cung Thủ', 'Phù Thủy'],
    ['Khói Ngoài Lạc Dương', 'Cửa Thành Phía Đông', 'Phố Chợ Đổ Nát', 'Đoàn Dân Dời Đô', 'Cầu Đá Sông Lạc', 'Xưởng Đúc Tiền', 'Ngự Uyển Hoang', 'Hành Lang Hoàng Cung', 'Thềm Điện Lửa', 'Thư Các Cháy Dở', 'Giếng Cung Bỏ Quên', 'Lầu Chuông Nứt', 'Chuồng Voi Cũ', 'Cửa Ngọ Môn', 'Điện Của Đổng Trác']),
  chapter('Hổ Lao Quan', 'Lữ Bố', ['Hoa Hùng', 'Lý Nho', 'Giả Hủ', 'Trương Liêu', 'Giáo Úy'],
    ['Chân Ải Hổ Lao', 'Đồn Canh Khe Núi', 'Doanh Trại Hoa Hùng', 'Bãi Đá Lăn', 'Chuồng Ngựa Chiến', 'Tường Thành Thấp', 'Lầu Tên Phía Nam', 'Cửa Ải Thứ Nhất', 'Cửa Ải Thứ Hai', 'Lều Các Chư Hầu', 'Chén Rượu Còn Ấm', 'Cửa Ải Thứ Ba', 'Vọng Lâu Gió Lộng', 'Dấu Móng Trên Đá', 'Ngựa Đỏ Trên Ải']),
  chapter('Quần Hùng Cát Cứ', 'Điển Vi', ['Nhan Lương', 'Văn Xú', 'Hàn Đương', 'Trình Phổ', 'Vu Cấm', 'Tuân Úc'],
    ['Trạm Thu Thuế', 'Khúc Sông Giới Tuyến', 'Đường Buôn Bị Chặn', 'Quán Trọ Ven Rừng', 'Thành Đất Nhỏ', 'Bến Thuyền Buôn', 'Đèo Gió Ngược', 'Trại Lính Đánh Thuê', 'Hành Lang Đêm', 'Chợ Phiên Vắng Khách', 'Kho Muối Ven Sông', 'Cây Cầu Hai Chủ', 'Sân Tập Song Kích', 'Trước Cửa Doanh', 'Người Giữ Cửa']),
  chapter('Trận Quan Độ', 'Viên Thiệu', ['Nhan Lương', 'Văn Xú', 'Trương Cáp', 'Giả Hủ', 'Quản Lộ', 'Giáo Úy'],
    ['Bờ Nam Sông Hoàng', 'Đồn Bạch Mã', 'Bến Diên Tân', 'Gò Cát Trống Trận', 'Tháp Bắn Tên', 'Hào Nước Quan Độ', 'Lối Tắt Trong Sương', 'Đoàn Xe Lương', 'Kho Lương Ô Sào', 'Đường Hầm Dưới Lũy', 'Trại Không Khói Bếp', 'Hàng Binh Qua Sông', 'Cờ Gãy Phía Bắc', 'Vòng Hào Cuối', 'Đại Doanh Viên Thiệu']),
  chapter('Ba Lần Cầu Hiền', 'Tào Nhân', ['Hứa Chử', 'Từ Hoảng', 'Vu Cấm', 'Nhạc Tiến', 'Tuân Úc', 'Quách Gia'],
    ['Đường Lên Núi', 'Suối Ngập Mưa', 'Lều Cỏ Thứ Nhất', 'Rừng Thông Tuyết', 'Dấu Giày Trên Tuyết', 'Lều Cỏ Thứ Hai', 'Khe Núi Bị Chặn', 'Cửa Sinh Cửa Tử', 'Lòng Trận Bát Môn', 'Cửa Thương Cửa Đỗ', 'Cửa Cảnh Cửa Kinh', 'Cửa Khai Phía Tây', 'Đồi Cao Nhìn Trận', 'Lối Ra Chính Tây', 'Phá Trận Tào Nhân']),
  chapter('Trận Xích Bích', 'Tào Tháo', ['Hạ Hầu Đôn', 'Trương Liêu', 'Tào Nhân', 'Hứa Chử', 'Chân Mật', 'Tuân Úc'],
    ['Bến Phàn Khẩu', 'Đoàn Thuyền Trinh Sát', 'Bãi Lau Trong Sương', 'Thuyền Cỏ Mượn Tên', 'Xích Sắt Nối Thuyền', 'Đài Cầu Gió', 'Trại Thủy Quân', 'Mũi Thuyền Lửa', 'Bờ Bắc Rực Cháy', 'Ván Thuyền Trôi', 'Bến Vớt Người', 'Đường Bùn Hoa Dung', 'Cầu Phao Đứt Đoạn', 'Vòng Thuyền Hộ Vệ', 'Kỳ Hạm Của Tào Tháo']),
  chapter('Tranh Hán Trung', 'Hạ Hầu Uyên', ['Trương Cáp', 'Tư Mã Ý', 'Từ Hoảng', 'Hạ Hầu Đôn', 'Chân Mật', 'Điển Vi'],
    ['Cửa Vào Đất Thục', 'Sạn Đạo Trên Vách', 'Kho Gạo Dưới Núi', 'Trại Trương Cáp', 'Sông Hán Đêm Trăng', 'Đỉnh Núi Đối Diện', 'Đường Hành Quân Gấp', 'Hàng Rào Bị Đốt', 'Sườn Núi Định Quân', 'Bữa Sáng Canh Ba', 'Trống Giục Lưng Đèo', 'Trại Trống Bên Sông', 'Vách Đá Cung Thủ', 'Bậc Đá Cuối Cùng', 'Đỉnh Định Quân']),
  chapter('Lửa Di Lăng', 'Lục Tốn', ['Tôn Quyền', 'Cam Ninh', 'Chu Thái', 'Hoàng Cái', 'Hàn Đương', 'Đại Kiều', 'Lữ Mông'],
    ['Cửa Khẩu Kinh Châu', 'Thuyền Khách Áo Trắng', 'Trại Ven Rừng', 'Bảy Trăm Dặm Doanh', 'Suối Cạn Mùa Khô', 'Gió Đổi Hướng', 'Rừng Bắt Lửa', 'Đường Lui Mã Yên', 'Bờ Sông Tro Tàn', 'Đá Xếp Bên Sông', 'Bóng Thuyền Đêm', 'Xóm Chài Bỏ Trống', 'Cầu Treo Khói Đen', 'Bến Đón Quan Vũ', 'Lửa Của Lục Tốn']),
  chapter('Bình Định Nam Trung', 'Mạnh Hoạch', ['Chúc Dung', 'Phù Thủy', 'Cung Thủ', 'Vu Cát', 'Giáo Úy', 'Hoa Hùng'],
    ['Đường Xuống Phương Nam', 'Sông Lô Mùa Nóng', 'Rừng Lá To', 'Suối Không Được Uống', 'Bản Làng Trên Cây', 'Trống Đồng Đêm Trăng', 'Bãi Voi Tắm', 'Hang Gió Độc', 'Lần Bắt Thứ Nhất', 'Lần Bắt Thứ Ba', 'Trại Phi Đao Chúc Dung', 'Lính Giáp Mây', 'Lần Bắt Thứ Năm', 'Thung Lũng Rắn Bạc', 'Lần Bắt Thứ Bảy']),
  chapter('Đường Ra Kỳ Sơn', 'Khương Duy', ['Từ Hoảng', 'Nhạc Tiến', 'Vu Cấm', 'Hứa Chử', 'Chân Mật', 'Tuân Úc'],
    ['Bản Biểu Trên Bàn', 'Xe Gỗ Chở Lương', 'Cửa Dương Bình', 'Ruộng Lúa Mì Lũng Tây', 'Đồn Nam An', 'Thành Thiên Thủy', 'Ngõ Nhỏ Ký Thành', 'Người Mẹ Bên Cửa', 'Trận Địa Giả', 'Quân Phục Trong Quân Phục', 'Cỏ Đương Quy', 'Thư Gửi Về Nhà', 'Lá Cờ Không Tên', 'Vây Mà Không Đánh', 'Ngọn Thương Ký Thành']),
  chapter('Mất Nhai Đình', 'Trương Cáp', ['Tư Mã Ý', 'Từ Hoảng', 'Hạ Hầu Đôn', 'Nhạc Tiến', 'Tuân Úc', 'Quách Gia'],
    ['Ngã Năm Nhai Đình', 'Bản Đồ Vẽ Vội', 'Trại Trên Đỉnh Núi', 'Con Suối Bị Chặn', 'Thùng Nước Cuối', 'Đêm Khát', 'Tiếng Lính Gọi Nhau', 'Lửa Dưới Chân Núi', 'Lối Mòn Người Hái Củi', 'Gò Cờ Vương Bình', 'Trống Giả Trong Rừng', 'Nhặt Lại Giáo Gãy', 'Cõng Nhau Xuống Núi', 'Chặn Hậu Ở Khe', 'Kỵ Binh Trương Cáp']),
  chapter('Thành Trống Gảy Đàn', 'Tư Mã Ý', ['Trương Cáp', 'Hạ Hầu Đôn', 'Hứa Chử', 'Chân Mật', 'Quách Gia', 'Từ Hoảng'],
    ['Tây Thành Vắng Lính', 'Chuyển Lương Trong Đêm', 'Hai Nghìn Người Ốm', 'Tin Ngựa Cấp Báo', 'Hạ Hết Cờ Xuống', 'Mở Bốn Cửa Thành', 'Ông Lão Quét Lá', 'Lư Hương Trên Lầu', 'Dây Đàn Thứ Nhất', 'Mười Lăm Vạn Quân', 'Khúc Đàn Không Run', 'Dây Đàn Đứt', 'Bụi Sau Đồi', 'Người Nghe Dưới Thành', 'Tư Mã Ý Dừng Ngựa']),
  chapter('Lửa Thượng Phương Cốc', 'Hạ Hầu Đôn', ['Tư Mã Ý', 'Trương Cáp', 'Nhạc Tiến', 'Hứa Chử', 'Quách Gia', 'Quản Lộ'],
    ['Ruộng Bên Sông Vị', 'Trâu Gỗ Ngựa Máy', 'Kho Lương Giả', 'Miệng Hồ Lô', 'Rơm Khô Trong Hốc Đá', 'Vờ Thua Lần Một', 'Vờ Thua Lần Hai', 'Mũ Vàng Rơi Lại', 'Cửa Cốc Khép Lại', 'Tên Lửa Trên Vách', 'Khói Đặc Lòng Cốc', 'Hạt Mưa Đầu Tiên', 'Than Hồng Tắt Dần', 'Kéo Người Khỏi Khói', 'Độc Nhãn Giữa Mưa']),
  chapter('Sao Rơi Gò Ngũ Trượng', 'Ngụy Diên', ['Trương Cáp', 'Từ Hoảng', 'Liêu Hóa', 'Chu Thương', 'Pháp Chính', 'Quan Bình'],
    ['Gió Thu Trên Gò', 'Bát Cháo Để Nguội', 'Sổ Quân Chép Tay', 'Bốn Mươi Chín Ngọn Đèn', 'Bộ Áo Gửi Sang', 'Đêm Thứ Nhất', 'Đêm Thứ Ba', 'Vì Sao Lay Động', 'Đêm Thứ Sáu', 'Bước Chân Ngoài Trướng', 'Đèn Đổ', 'Mời Hoa Đà', 'Đường Rút Trong Sương', 'Sạn Đạo Bị Đốt', 'Ngụy Diên Chặn Đường']),
  chapter('Loạn Cao Bình Lăng', 'Giả Hủ', ['Lý Nho', 'Tư Mã Ý', 'Hứa Chử', 'Tào Nhân', 'Tuân Úc', 'Trương Cáp'],
    ['Đoàn Xe Đi Tảo Mộ', 'Người Ốm Giả Vờ', 'Kho Vũ Khí Mở Khóa', 'Cầu Phao Sông Lạc', 'Cửa Thành Đóng Sớm', 'Chiếu Chỉ Viết Sẵn', 'Lời Thề Bên Sông', 'Đêm Do Dự', 'Bao Gạo Trên Lưng Ngựa', 'Ngõ Quan Văn', 'Nhà Ai Còn Đèn', 'Dân Trốn Dưới Hầm', 'Thư Hứa Tha Tội', 'Bàn Cờ Giữa Điện', 'Người Đổi Chủ Ba Lần']),
  chapter('Đường Mòn Âm Bình', 'Trương Liêu', ['Nhạc Tiến', 'Từ Hoảng', 'Điển Vi', 'Hạ Hầu Uyên', 'Quách Gia', 'Vu Cấm'],
    ['Bảy Trăm Dặm Không Người', 'Đục Núi Mở Lối', 'Cầu Dây Mây', 'Lương Khô Ngày Thứ Mười', 'Quấn Chăn Lăn Dốc', 'Vách Ma Thiên', 'Đồn Bỏ Trống', 'Giang Du Thất Thủ', 'Tám Trăm Người Áo Ướt', 'Lửa Hiệu Không Cháy', 'Cha Con Miên Trúc', 'Rừng Trúc Đêm', 'Đường Tắt Người Gùi Muối', 'Chặn Ở Chân Dốc', 'Trương Liêu Tới Nơi']),
  chapter('Bến Kiến Nghiệp', 'Tôn Quyền', ['Cam Ninh', 'Chu Thái', 'Thái Sử Từ', 'Lữ Mông', 'Tôn Thượng Hương', 'Lỗ Túc'],
    ['Ván Gỗ Trôi Sông', 'Cọc Sắt Giữa Dòng', 'Bè Rơm Mở Lối', 'Xích Ngang Sông', 'Đuốc Dầu Vừng', 'Bến Ngưu Chử', 'Chuông Gió Cam Ninh', 'Vết Sẹo Chu Thái', 'Phòng Gươm Quận Chúa', 'Lầu Thạch Đầu', 'Thuyền Hoa Tắt Đèn', 'Ghế Của Chu Du', 'Tiệc Không Rượu', 'Cờ Hàng Chưa Kéo', 'Ngô Hầu Trên Bến']),
  chapter('An Thành Thống Nhất', 'Tả Từ', ['Lữ Bố', 'Đổng Trác', 'Trương Giác', 'Tào Tháo', 'Tư Mã Ý', 'Điêu Thuyền'],
    ['Đường Về Nhà', 'Ba Nước Gửi Thư', 'Chiếc Ấn Trong Hộp', 'Người Lạ Uống Rượu', 'Bóng Khăn Vàng', 'Bóng Kinh Thành Cháy', 'Bóng Ngựa Đỏ', 'Bóng Thuyền Lửa', 'Sương Phủ Bốn Cửa', 'Ngai Giữa Vườn Đào', 'Tấm Gương Đồng', 'Những Người Đã Thua', 'Chuông Nứt Im Tiếng', 'Bát Rượu Thứ Tư', 'Trò Cuối Của Tả Từ']),
];

for (const { name, stages } of module.exports) {
  if (stages.length !== 15 || new Set(stages).size !== 15) throw Error(`${name}: cần đúng 15 tên ải`);
}
