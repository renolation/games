# Mốc 0: tạm dừng ngày 25/12/2026

Phuoc yêu cầu dừng vì máy Mac nặng. Không build, không mở máy ảo cho tới khi được bảo tiếp. Khi làm tiếp: ưu tiên điện thoại thật; nếu dùng máy ảo thì tối đa 2 nhân CPU.

Đã có: project Android và iOS, màn thử, luật tên và trùng tên, Kotlin cho ba đường chọn ảnh, đổi ảnh, lưu, thùng rác. 20 test từng qua; sau đó sửa một lỗi kiểu dữ liệu, analyze sạch nhưng chưa chạy lại test và build. Chưa commit.

Kết quả tạm (máy ảo Android 17, chọn thư mục, không có quyền thư viện, 13/202 file):
- 11 ảnh đổi được, 2 file hỏng cố ý báo lỗi, lô không dừng, app không văng.
- Log báo đúng tên và ngày; chưa kiểm độc lập trên JPG.
- GPS mất khi chưa có quyền; chưa thử khi có quyền.
- Bộ nhớ cao nhất 317 MB. Tốc độ chưa dùng được vì Mac quá tải.
- Bộ chọn hệ thống tối đa 100 ảnh mỗi lần.
- Gói image đọc đúng một PSD nhiều lớp và giữ ngày trong TIFF.

Chưa làm: thư viện, bộ chọn hệ thống, đủ 200 ảnh, Ultra so với High, thùng rác, ngày trong PNG/WebP/HEIC, chạy nền, thẻ nhớ, máy thật.

Ảnh HEIC mẫu và máy ảo nằm trong thư mục tạm của Mac, có thể phải tạo lại.
