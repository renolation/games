# Dữ kiện cho trang cửa hàng

Lấy từ mã nguồn và manifest bản release ngày 26/12/2026, bản 1.0.0 (1) đã lên kênh internal. Tệp nguồn ghi trong ngoặc.

## Định dạng (`photo_format.dart`, `sniff_format.dart`, `android_photo_converter.dart`)

- **Đọc được, 13 loại:** JPG, PNG, WebP, HEIC (cả HEIF), AVIF, TIFF, GIF, BMP, ICO, TGA, PSD, PNM (PPM, PGM, PBM), EXR.
- **Ghi được, 9 loại:** JPG, PNG, WebP, HEIC, TIFF, GIF, BMP, ICO, TGA.
- Có điều kiện, không được viết như thể máy nào cũng làm được:
  - Đọc và ghi HEIC tùy máy. Máy không ghi được thì app ẩn HEIC khỏi danh sách xuất.
  - Đọc AVIF cần Android 12.
  - PSD lấy ảnh đã gộp lớp; PSD CMYK hoặc bảng màu thì báo không đọc được.
  - GIF và WebP động chỉ lấy khung đầu, app báo trước và sau khi đổi.
  - ICO tối đa 256 px. GIF còn 256 màu.
- **Không đọc:** RAW (DNG, CR2, CR3, NEF, ARW), JPEG XL, SVG, PDF.
- App cần Android 10 trở lên (minSdk 29), targetSdk 36. Không đổi kích thước ảnh, trừ ICO.
- Chất lượng cho JPG, HEIC, WebP: Ultra 100, High 92 (mặc định), Medium 80, Small 65.

## Cách chọn ảnh

Thư viện trong app (lọc theo định dạng, chọn tất cả), cả một thư mục kể cả thư mục con, từng file, bộ chọn ảnh của hệ thống (tối đa 100 ảnh mỗi lần mở trên máy đã thử).

## Tên, ngày, vị trí (`ExifData.kt`, `PhotoConverter.kt`, `output_name.dart`)

| | Giữ khi | Mất khi |
|---|---|---|
| Tên file | Mặc định. Trùng thì thêm ` (1)`, không ghi đè | Tắt trong Options, hoặc chọn bằng bộ chọn của hệ thống khi chưa cấp quyền |
| Ngày chụp | Mặc định, với JPG, PNG, WebP, HEIC, TIFF. Ảnh không có ngày thì dùng ngày hệ thống lưu | Đổi sang GIF, BMP, ICO, TGA; hoặc tắt trong Options |
| Vị trí (GPS) | Mặc định, cùng 5 định dạng trên, **và** đã cấp quyền đọc ảnh | Đổi sang GIF, BMP, ICO, TGA; tắt trong Options; hoặc chưa cấp quyền, kể cả khi chọn thư mục |

- App báo số ảnh không giữ được tên hoặc vị trí ở màn kết quả.
- Hãng máy, đời máy, thông số chụp, tên tác giả, ghi chú được chép sang và **không có nút tắt**. Không viết "xóa hết dữ liệu ẩn".
- Ảnh gốc không bị sửa. Muốn bỏ thì app đưa vào thùng rác sau khi người dùng bấm và Android hỏi lại (Android 11 trở lên).

## Quyền trong manifest release

| Quyền | Dùng để |
|---|---|
| READ_MEDIA_IMAGES (Android 13+), READ_EXTERNAL_STORAGE (tới Android 12) | Liệt kê ảnh theo định dạng, giữ tên, thùng rác |
| READ_MEDIA_VISUAL_USER_SELECTED (Android 14+) | Khi người dùng chỉ cho một số ảnh |
| ACCESS_MEDIA_LOCATION | Giữ vị trí có sẵn trong ảnh. App không đọc vị trí của máy |
| FOREGROUND_SERVICE, _MEDIA_PROCESSING, _DATA_SYNC, WAKE_LOCK | Đổi tiếp khi người dùng rời app |
| POST_NOTIFICATIONS | Tiến độ và nút Stop |
| INTERNET, ACCESS_NETWORK_STATE | Quảng cáo và cửa hàng. Việc đổi ảnh không cần mạng |
| com.android.vending.BILLING | Mua gói |
| AD_ID, ACCESS_ADSERVICES_AD_ID, _ATTRIBUTION, _TOPICS | Do SDK quảng cáo thêm vào |

- Không có quyền camera, micro, vị trí, danh bạ, hay quản lý mọi file.
- Foreground service `ConversionService`, loại `mediaProcessing` (Android 15 trở lên), `dataSync` (bản cũ hơn). Chỉ chạy khi có lô đang đổi do người dùng bấm.

## Dữ liệu lưu trên máy (shared_preferences)

- Cài đặt: `format`, `quality`, `keep_name`, `keep_date`, `keep_location`, `folder_uri`, `folder_label`.
- `points`, `plan`, `last_batch` (số ảnh, định dạng, thời điểm, địa chỉ vài ảnh xem trước).
- `photo_access` (đã hỏi quyền chưa), `unfinished_files` (file đang ghi dở, để dọn nếu app bị đóng).
- File tạm trong cache khi đang đổi, xóa sau từng ảnh.
- Manifest không tắt sao lưu, nên Android có thể sao lưu các mục trên vào tài khoản Google của người dùng. Ảnh không nằm trong đó.

## Dữ liệu ra khỏi máy

- Ảnh, tên file, EXIF: mã của app không gửi đi đâu. App không có server và không có tài khoản.
- **Google Mobile Ads** (`google_mobile_ads` 9.3.0): có gửi dữ liệu cho Google, gồm mã quảng cáo. Chỉ có quảng cáo có thưởng, tải khi mở màn Limit. Hiện dùng ID thử nghiệm.
- **Google Play Billing** (`in_app_purchase`): hỏi giá, mua, khôi phục. Chưa có sản phẩm nên màn mua gói chưa có giá.
- **Hỏi đồng ý (UMP): đã có trong code**, chạy trước lần tải quảng cáo đầu; Options hiện `Ad privacy choices` khi luật yêu cầu. Chưa thử được với hộp hỏi thật, vì cần tin nhắn đồng ý tạo trong AdMob và ID thật.
- **PostHog** (`posthog_flutter`, từ bản 1.0.1 (2)): gửi thống kê ẩn danh gồm mở app, rời app, tên màn hình, đời máy, phiên bản, mã ngẫu nhiên của app. Không gửi ảnh, tên file hay thư mục. Không có Firebase hay báo lỗi tự động.
- Mẫu Data safety phải khai theo tài liệu của Google cho hai SDK trên. **Không viết "không thu thập dữ liệu".** Câu dùng được: `Your photos are not uploaded`.

## Point và quảng cáo (`limit_config.dart`)

10 point tặng lần đầu; 1 point đổi 1 ảnh; lô từ 5 ảnh trở xuống miễn phí; 1 quảng cáo có thưởng được 1 point; ảnh lỗi không trừ. Không có banner và quảng cáo xen kẽ.

## Giao diện

- Nền `#FFFFFF`, chữ `#17181A`, chữ phụ `#5B5F66`, đường kẻ `#DCDEE2`, viền nút `#7A7F87`, nền phụ `#F2F3F5`, màu nhấn `#FFD21F` với chữ `#17181A`. Chỉ có giao diện sáng.
- Font Archivo, giấy phép OFL, tệp `assets/fonts/Archivo.ttf`.
- App chỉ có tiếng Anh. Trang cửa hàng tiếng Việt phải nói rõ điều này.
- Icon trong bản 1.0.0 (1) là icon mặc định của Flutter. Icon mới đã nằm trong mã (`store/gen_app_icon.py`), sẽ có từ bản build 2.

## Ảnh màn hình gốc, `store/raw/`

1080 x 1920, PNG 24-bit, không kênh trong suốt: `01-picker`, `02-formats`, `03-options`, `04-converting`, `05-done`, thêm `06-selected`.

- Chụp trên máy ảo Android 17 bằng **bản debug cùng mã nguồn** với bản đã tải lên, vì bản release không nạp được đủ point cho lô 42 ảnh. Không có nhãn debug. Giờ và pin là chế độ demo của Android.
- Ảnh trong thư viện do tôi tự vẽ bằng script, không lấy từ ngoài.
- `05-done` chụp lại bằng lô 42 PNG có thêm nhiễu hạt, đổi sang JPG High: `134 MB before, 17 MB now`. Ảnh cũ (HEIC, 2.6 MB thành 9.0 MB) nằm ở `store/backup/05-done-heic.png`. Không dùng con số trong ảnh để quảng cáo.

## Tệp mà `fastlane listing app:photo_converter` đọc

Gốc: `photo_converter/android/fastlane/metadata/android/`, mỗi ngôn ngữ một thư mục, `en-US/` và `vi/`:

```
title.txt               tối đa 30 ký tự
short_description.txt   tối đa 80
full_description.txt    tối đa 4000
images/icon.png              512 x 512
images/featureGraphic.png    1024 x 500
images/phoneScreenshots/*.png   xếp theo tên file
changelogs/<số build>.txt    lệnh internal dùng, listing bỏ qua
```

- Đã có thư mục nào thì phải đủ ba tệp chữ, thiếu là lệnh dừng. Ảnh do `store/gen.py` tạo, chạy lại sau khi đổi ảnh gốc.
- Trang cửa hàng `en-US` và `vi` đã tải lên ngày 26/12/2026, đọc lại từ Google khớp với các tệp này.
- `listing` ghi đè cả ảnh trên store (`sync_image_upload`), có hỏi lại trước khi làm. Thêm `dry_run:true` thì Google chỉ kiểm tra, không lưu.

## Khác với CLAUDE.md

1. Ảnh trong suốt đổi sang **HEIC** cũng được đặt trên nền trắng. CLAUDE.md chỉ ghi JPG, BMP, GIF.
2. CLAUDE.md ghi cài lại app thì được tặng lại point. Vì sao lưu của Android đang bật, máy có thể khôi phục số point cũ.
3. CLAUDE.md ghi ba đường chọn ảnh; app có thêm nút chọn từng file ngay ở màn đầu.
4. Dữ liệu máy ảnh (hãng, đời máy, tác giả) luôn được chép sang; CLAUDE.md không nói tới.
