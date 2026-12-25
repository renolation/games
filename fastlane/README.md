# Đưa app lên Google Play bằng fastlane

Một bộ lệnh dùng chung cho mọi app trong repo, chỉ cho Android. Tên gói và phiên bản được đọc từ `android/app/build.gradle(.kts)` và `pubspec.yaml` của từng app, không khai báo lại ở đây.

Chạy mọi lệnh ở thư mục gốc của repo. Cài một lần: `brew install fastlane`.

## Các lệnh

| Lệnh | Việc làm |
|---|---|
| `fastlane status` | Xem app nào đủ điều kiện, còn thiếu gì. Không cần khóa Google Play |
| `fastlane build app:sinh_ton_mini` | Build AAB và kiểm tra chữ ký. Không tải lên |
| `fastlane check app:sinh_ton_mini` | Thử khóa Google Play, liệt kê bản đang có ở từng kênh |
| `fastlane internal app:sinh_ton_mini` | Build rồi tải lên kênh thử nghiệm nội bộ |
| `fastlane promote app:sinh_ton_mini to:production` | Chuyển bản mới nhất từ `internal` sang kênh khác. Hỏi lại trước khi làm |
| `fastlane listing app:sinh_ton_mini` | Ghi đè tên, mô tả, ảnh trên trang cửa hàng. Hỏi lại trước khi làm |

- Thêm `dry_run:true` vào `internal` hoặc `listing` để Google kiểm tra mà không lưu thay đổi.
- `promote` nhận thêm `from:alpha`. `alpha` là thử nghiệm kín, `beta` là thử nghiệm mở. Kênh thử nghiệm kín tự đặt tên chưa được hỗ trợ.
- App chưa từng phát hành ở kênh nào có thể chỉ nhận bản nháp: thêm `status:draft` vào `internal`, rồi phát hành trên Play Console.

## Mỗi lần ra bản mới

1. Tăng số sau dấu `+` ở `version` trong `pubspec.yaml`, ví dụ `1.0.1+2`. Play không nhận lại số đã dùng.
2. Viết ghi chú phát hành ở `<app>/android/fastlane/metadata/android/vi/changelogs/2.txt`, tối đa 500 ký tự.
3. `fastlane internal app:<app>`, cài thử từ Play, rồi `fastlane promote`.

## Khóa Google Play, làm một lần cho mọi app

1. Tạo hoặc chọn một project ở [Google Cloud](https://console.cloud.google.com/projectcreate).
2. Bật [Google Play Android Developer API](https://console.developers.google.com/apis/api/androidpublisher.googleapis.com/) cho project đó.
3. Mở [Service accounts](https://console.cloud.google.com/iam-admin/serviceaccounts), bấm **Create service account**, đặt tên rồi bấm **Done**. Chép email của tài khoản vừa tạo.
4. Ở dòng của tài khoản đó: menu ba chấm, **Manage keys**, **Add key**, **Create new key**, **JSON**. Trình duyệt tải về một file `.json`.
5. Mở [Người dùng và quyền](https://play.google.com/console/users-and-permissions) trên Play Console, mời email ở bước 3. Cấp quyền xem thông tin app, phát hành lên kênh thử nghiệm, phát hành chính thức và quản lý trang cửa hàng.
6. Chuyển file vào chỗ fastlane tìm, đổi tên file nguồn cho đúng:

   ```bash
   mkdir -p ~/.config/google-play && mv ~/Downloads/TEN_FILE.json ~/.config/google-play/service-account.json && chmod 600 ~/.config/google-play/service-account.json
   ```

7. Thử: `fastlane check app:sinh_ton_mini`.

File này cho phép phát hành app thay bạn. Không commit, không gửi qua chat. Muốn để chỗ khác thì đặt biến `SUPPLY_JSON_KEY`, nhưng phải nằm ngoài repo.

## Thêm app mới

1. Đặt `applicationId` thật. Play không nhận `com.example.*`, và không đổi được sau khi đã tải bản đầu.
2. Tạo `android/key.properties` và cấu hình ký bản release như `sinh_ton_mini/android/app/build.gradle.kts`.
3. Tạo nội dung cửa hàng ở `<app>/android/fastlane/metadata/android/<ngôn ngữ>/`, theo mẫu của `sinh_ton_mini`.
4. Chạy `fastlane status` đến khi không còn mục thiếu, rồi `fastlane build app:<app>`.
5. Tạo app trên Play Console và tải AAB đầu tiên bằng tay. Từ bản thứ hai trở đi dùng `fastlane internal`.
