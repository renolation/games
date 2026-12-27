# CLAUDE.md: Photo Converter

App đổi định dạng ảnh hàng loạt, chạy hoàn toàn trên điện thoại. `photo_converter` là tên thư mục, **tên trên store chưa chốt**: dùng hằng `AppStrings.appName`, không viết cứng.

- Nền tảng phát hành: **Android, trên Google Play**. Máy ảo iPhone chỉ dùng để xem và thử giao diện cho nhẹ máy, xem mục 11. Chưa làm bản iOS.
- Tên gói: `com.renolation.converter`, không đổi được sau bản đầu trên Google Play. Phát hành bằng `../fastlane/README.md`, chỉ kênh internal khi chủ dự án chưa yêu cầu khác.
- Giao diện tiếng Anh. Không tài khoản, không server. Ảnh không bao giờ rời máy.

Đọc `../CLAUDE.md` trước để biết quy ước kiến trúc, Riverpod và kiểm thử. File đó viết cho game: app này **không dùng Flame** và chữ hiển thị là **tiếng Anh**. Khác nhau ở đâu thì theo file này.

Bản vẽ: `docs/blueprint/`. Bản vẽ khác file này thì theo file này.

**[đề xuất]** nghĩa là chủ dự án chưa xác nhận, hỏi lại trước khi code phần đó. **[cần thử]** nghĩa là chưa kiểm chứng, phải thử ở mốc 0.

**Trạng thái 26/12/2026** (chưa commit)

| Mốc | Tình trạng |
|---|---|
| 0. Thử rủi ro | **Đạt trên máy ảo Android 17, chưa thử máy thật.** 200/200 HEIC mẫu qua cả ba đường, đúng ngày và chiều; tên và vị trí đúng ở thư viện và thư mục, bộ chọn không quyền thì Android giấu. 2 file hỏng báo lý do. 190 đến 291 giây, đỉnh bộ nhớ khoảng 500 MB. Còn thiếu: máy thật, thẻ nhớ |
| 1. Luật | Xong, có unit test |
| 2. Định dạng | Đạt trên máy ảo: 17 file mẫu ghi ra cả 9 định dạng, thêm PSD lớp nén ZIP. JPG Ultra nặng gấp 3 đến 3,5 lần High (ảnh mẫu tự tạo và hình nền, chưa đo ảnh chụp thật) |
| 3. Màn hình | Đã xem đủ các màn trên máy ảo Android, ảnh ở `docs/screenshots/android`. Chưa xem trên máy ảo iPhone và máy thật |
| 4. Chạy nền | Đạt trên máy ảo: thông báo, Stop ở app và ở thông báo, buộc tắt giữa lúc ghi, hết dung lượng, lưu vào thư mục riêng. Không còn file dở, ảnh gốc không đổi. Chưa thử giới hạn 6 giờ |
| 5. Thu phí | Point, `Limit` và quảng cáo thử nghiệm đúng mục 6. `Plans` mới xem được trạng thái không tải được giá. Chưa mua thử, vì chưa có sản phẩm trên Google Play |

Trên HiBy R4 (Android 12, API 31), bản release mở được, đổi 7/9 file mẫu qua đường thư mục, 2 file hỏng báo đúng lý do. Chưa thử lô 200, thư viện, thẻ nhớ và chạy nền trên máy này.

Bản 1.0.0 (1) đã lên kênh internal của Google Play ngày 26/12/2026, trạng thái `completed`, ký bằng khóa upload chung với `sinh_ton_mini`. Từ đây tên gói cố định, bản sau phải tăng số build. Icon trong bản đó vẫn là icon mặc định của Flutter; icon mới đã có trong mã, cần ra bản build 2 trước khi sang kênh khác. Trang cửa hàng `en-US` và `vi` đã lên ngày 26/12/2026, nguồn ở `store/` và `android/fastlane/metadata/android/`.

Bản release phải được mở thử trên máy trước khi phát hành: R8 từng xóa mất hàm khởi tạo của WorkManager (đi kèm quảng cáo) làm app văng ngay khi mở, trong khi bản debug vẫn chạy. Luật giữ mã nằm ở `android/app/proguard-rules.pro`.

## 1. Thứ tự ưu tiên

1. Không làm mất hay hỏng ảnh gốc.
2. Giữ đúng tên file, ngày chụp, chiều ảnh, vị trí.
3. Chạy hết lô lớn, không văng app.
4. Đọc được nhiều định dạng.
5. Nhanh.

Lý do: review xấu của các app cùng loại chê nhiều về tên file, ngày chụp, thứ tự ảnh, phải đổi từng tấm và quảng cáo sau mỗi tấm.

## 2. Phạm vi

**Đợt 1:** chọn nhiều ảnh, lọc thư viện theo định dạng, chọn thư mục, đổi hàng loạt, chọn chất lượng, giữ tên, ngày, vị trí, chọn nơi lưu, chia sẻ, đưa ảnh gốc vào thùng rác khi được yêu cầu.

**Đợt 2 [đề xuất]:** đọc RAW, JPEG XL, SVG, JPEG 2000; ghi AVIF, PDF.

**Không làm:** kết nối máy ảnh qua Wi-Fi hay Bluetooth, video, âm thanh, Word, chỉnh sửa ảnh, tài khoản, server, đồng bộ đám mây.

## 3. Định dạng

Nguồn: [Android supported formats](https://developer.android.com/media/platform/supported-formats), [gói image](https://pub.dev/packages/image), xem ngày 24/12/2026.

**Đọc, đợt 1**

| Định dạng | Cách đọc trên Android | Điều kiện |
|---|---|---|
| JPG, PNG, WebP, BMP, GIF | Hệ điều hành | GIF và WebP động chỉ lấy khung đầu; app báo ở màn `Selected` và ở kết quả |
| HEIC, HEIF | Hệ điều hành | Android 9 trở lên, **tùy máy**. Hỏi `ImageDecoder.isMimeTypeSupported("image/heif")` |
| AVIF | Hệ điều hành | Android 12 trở lên |
| TIFF | Bộ đọc riêng `tiff_reader.dart` | Gói `image` đọc TIFF nén ZIP có predictor ra ảnh đen mà không báo lỗi. Riêng Fax và JPEG trong TIFF vẫn dùng gói `image` |
| PSD, TGA, ICO, PNM, EXR | Gói `image` | PSD lấy ảnh đã gộp lớp. PSD CMYK và bảng màu thì báo không đọc được |

Bỏ PVR: gói `image` đọc sai cả file do chính nó ghi. Hồ sơ màu (ICC) trong TIFF và PSD bị bỏ qua nên màu AdobeRGB có thể lệch nhẹ.

**Ghi, đợt 1**

| Định dạng | Cách ghi trên Android | Giữ ngày trong file |
|---|---|---|
| JPG, PNG, WebP | `Bitmap.compress`, rồi ghi EXIF | Có, đã thử trên máy ảo |
| HEIC | `HeifWriter`, Android 10 trở lên, tùy máy | Có, đã thử trên máy ảo; máy thật [cần thử] |
| TIFF | Bộ ghi riêng `tiff_writer.dart` | Có, đã test đọc lại ngày và vị trí |
| GIF, BMP, ICO, TGA | Gói `image` | Không, nói rõ trên màn Formats |

- Máy không hỗ trợ định dạng nào thì ẩn định dạng đó, không hiện rồi báo lỗi.
- Nhận loại file bằng các byte đầu, không tin đuôi file.
- Ảnh trong suốt đổi sang JPG, BMP, GIF thì đặt trên nền trắng.
- ICO tối đa 256 x 256. Ảnh lớn hơn thì thu nhỏ, giữ tỉ lệ.
- Không ghi "supports all formats" ở bất kỳ đâu. Chỉ liệt kê định dạng đã qua test bằng file mẫu.

**Đợt 2, điều đã biết**

- RAW (DNG, CR2, CR3, NEF, ARW, RAF): `rawkit` dùng LibRaw nhưng trang gói không ghi hỗ trợ Android, nên phải tự build LibRaw.
- JPEG XL, ghi AVIF: `imcodec_native` có hỗ trợ, nhưng còn rất mới và kèm codec LGPL-3.0. Trang gói nói giấy phép codec không bao gồm hết quyền bằng sáng chế HEVC.
- iOS có ImageIO đọc sẵn nhiều loại RAW, AVIF (iOS 16) và JPEG XL (iOS 17), nhưng không ghi được WebP. Nguồn là bảng do cộng đồng lập, phải thử lại.

## 4. Quyền đọc ảnh

Ba đường vào, đường nào cũng đổi được ảnh:

| Đường | Quyền | Được gì |
|---|---|---|
| Thư viện trong app | `READ_MEDIA_IMAGES`, `ACCESS_MEDIA_LOCATION` | Lọc theo định dạng, tên thật, vị trí, thùng rác |
| Chọn thư mục | Hệ thống hỏi theo từng thư mục | Tên file; giữ quyền qua lần mở sau |
| Bộ chọn ảnh của hệ thống | Không cần | Đổi ảnh; mất tên thật và vị trí khi chưa cấp quyền (đã thấy trên máy ảo), app báo rõ |

- **Chính sách Google Play:** quyền đọc cả thư viện chỉ được dùng khi chức năng chính cần và bộ chọn của hệ thống không đủ. Phải khai báo trong Play Console, và app phải vẫn dùng được khi người dùng từ chối. Người dùng đồng ý và xử lý offline **không được nêu là ngoại lệ**. Nguồn: [Play Console Help](https://support.google.com/googleplay/android-developer/answer/14115180).
- Lý do để khai báo: tìm mọi ảnh theo định dạng trong máy và đổi hàng loạt, giữ nguyên tên và vị trí. Bộ chọn của hệ thống không làm được việc này. Google vẫn có thể từ chối.
- Vì vậy đường đọc thư viện nằm sau cờ `--dart-define=PHOTO_LIBRARY=false`. Tắt cờ và bỏ quyền khỏi manifest thì app vẫn chạy đủ bằng hai đường còn lại.
- Chỉ xin quyền sau khi người dùng bấm `Choose photos` và đọc màn `Access`. Không xin lúc mở app.
- Android 14 trở lên cho phép chỉ cấp một số ảnh: hiện các ảnh đó và nút để chọn thêm.
- Không chọn được gốc bộ nhớ và thư mục `Download` qua hộp chọn thư mục (Android 11 trở lên). Với file ở đó thì mở hộp chọn từng file.
- Chữ nói về riêng tư là `Your photos are not uploaded`. Không viết "không thu thập dữ liệu", vì AdMob và PostHog có thu thập.

## 5. Luật đổi ảnh

Viết bằng Dart thuần trong `domain`, có unit test.

- Tên mới = tên gốc, thay đuôi. Trùng tên thì thêm ` (1)`, ` (2)`. Không ghi đè.
- Mặc định lưu vào `Pictures/Converted`. Riêng TGA vào `Download/Converted`, vì Android không nhận TGA trong thư mục ảnh. Chọn thư mục khác thì ghi qua hộp chọn thư mục của Android; nơi đó không có trạng thái chờ, nên app ghi sổ tên file đang dở để xóa nếu bị đóng giữa chừng.
- Ngày chụp lấy từ EXIF. Không có thì dùng ngày hệ thống lưu cho ảnh, không tự đặt ngày hôm nay.
- Vị trí: mặc định giữ, có công tắc tắt. Tắt thì xóa hết dữ liệu GPS trong file mới.
- Xoay ảnh đúng một lần: đã xoay điểm ảnh thì đặt Orientation về 1.
- Chất lượng JPG, HEIC và WebP có bốn mức, mặc định High. Các số là [đề xuất]:
  - **Ultra** (giữ gần bản gốc nhất): JPG và HEIC 100, WebP không mất chất lượng (Android 10 trở lên). Ảnh gốc đã cùng định dạng và không phải sửa gì thì chép nguyên file.
  - High 92, Medium 80, Small 65.
  - Dòng mô tả của Ultra là `Original size, top quality`. Không viết `lossless` hay `100% original` cho JPG, vì đổi sang JPG luôn mất một chút dữ liệu.
- PNG, TIFF, GIF, BMP, ICO, TGA ẩn mục chất lượng.
- Không giảm kích thước ảnh, trừ ICO.
- Xử lý từng ảnh một. Ước lượng bộ nhớ từ kích thước ảnh trước khi giải mã; quá mức thì báo `Too large for this phone` và làm ảnh kế.
- Ghi vào mục đang chờ của MediaStore, mở lại để kiểm tra kích thước, đúng mới công bố. Lỗi thì xóa file dở.
- Một ảnh lỗi không dừng cả lô. Cuối lô liệt kê từng ảnh và lý do.
- Bấm Stop: giữ các ảnh đã xong.
- Hết dung lượng: dừng lô ngay. Ảnh đang làm dở vẫn nằm trong phần chưa đổi, có nút đổi tiếp.
- Ra khỏi app: vẫn chạy, có thông báo tiến độ và nút Stop. Foreground service loại `mediaProcessing` từ Android 15, `dataSync` ở bản cũ hơn. Android cho tối đa 6 giờ mỗi 24 giờ, hết giờ thì dừng như bấm Stop. Nguồn: [Foreground service types](https://developer.android.com/develop/background-work/services/fgs/service-types). Đã thử trên máy ảo, trừ giới hạn 6 giờ.
- Vuốt tắt app thì lô dừng. Lần mở sau xóa file dở; ảnh đã xong và point đã trừ được ghi sau từng ảnh.

**Ảnh gốc**

- Không bao giờ tự xóa. Chỉ hỏi sau khi lô kết thúc, và chỉ với ảnh đã đổi thành công.
- Android 11 trở lên dùng `createTrashRequest` để đưa vào thùng rác, **không** dùng `createDeleteRequest` vì lệnh đó xóa hẳn. Chữ trên nút là `Move 24 HEIC originals to trash`, số và định dạng theo lô.
- Không làm được thùng rác thì ẩn nút. Android không coi TGA và EXR là ảnh, nên hai loại này không vào thùng rác được.

## 6. Quảng cáo và thu phí

- **Point:** 1 point đổi 1 ảnh. 1 quảng cáo có thưởng được 1 point. Quảng cáo **không** mở cả lô.
- **Tặng 10 point** khi dùng app lần đầu, chỉ một lần.
- **Lô từ 5 ảnh trở xuống:** miễn phí, không trừ point. Chủ dự án chốt ngày 25/12/2026.
- **Lô trên 5 ảnh:** mỗi ảnh tốn 1 point. Thiếu point thì hiện màn `Limit`: xem quảng cáo để thêm point, mua gói, hoặc chỉ đổi `max(5, points)` ảnh đầu.
- Chỉ trừ point cho ảnh **đổi thành công**, trừ từng ảnh khi xong. Ảnh lỗi hoặc bấm Stop thì không mất point. Đổi đúng 5 ảnh miễn phí của lô lớn thì không trừ.
- Chỉ cộng point khi SDK quảng cáo báo đã nhận thưởng. Point cộng dồn, không hết hạn, không mua bán, không chuyển cho người khác, không đổi ra tiền hay quà.
- Màn `Limit` phải nói rõ số point đang có, số còn thiếu và 1 quảng cáo được 1 point, vì AdMob yêu cầu nói rõ phần thưởng và số quảng cáo cần xem. Nguồn: [chính sách AdMob](https://support.google.com/admob/answer/7313578).
- Không tự phát quảng cáo kế tiếp. Mỗi quảng cáo là một lần người dùng bấm.
- Không tải được quảng cáo: báo `No ad available right now`, không cộng point. Vẫn đổi được phần miễn phí.
- Các số `pointsPerAd = 1`, `pointsPerPhoto = 1`, `welcomePoints = 10`, `freeBatchSize = 5` nằm trong một file cấu hình. Point lưu trong máy, cài lại app thì được tặng lại; chấp nhận ở đợt 1.
- Người đã mua gói: không giới hạn số ảnh, không quảng cáo.

| Gói | Giá Mỹ [đề xuất] | Giá Việt Nam [đề xuất] |
|---|---|---|
| Trọn đời, mua một lần, chọn sẵn | 9,99 USD | 149.000 đ |
| Năm, tự gia hạn | 5,99 USD | 99.000 đ |
| Tháng, tự gia hạn | 1,99 USD | 29.000 đ |

- Giá hiển thị lấy từ Google Play lúc chạy, không viết cứng trong app.
- Màn `Plans` phải ghi rõ giá, chu kỳ, tự gia hạn, cách hủy, và app vẫn dùng được khi không mua. Màn Options có đường dẫn tới trang quản lý gói của Google Play. Nguồn: [chính sách subscription](https://support.google.com/googleplay/android-developer/answer/9900533).
- Không có gói tuần và không dùng thử: ảnh miễn phí và quảng cáo đã là cách dùng thử.
- Trạng thái gói lưu trong máy để dùng offline, đối chiếu lại với Google Play khi có mạng.
- Không quảng cáo lúc mở app, thoát app, đang đổi ảnh. Đợt 1 không có banner và quảng cáo xen kẽ.
- Nút quảng cáo nói rõ phải làm gì và được gì. Kiểm tra chính sách AdMob trước khi code.
- Màn `Limit` tải sẵn quảng cáo khi mở. Hộp hỏi đồng ý (UMP) hiện trước lần tải đầu, ở nơi luật yêu cầu; khi đó Options có thêm mục `Ad privacy choices`.
- Mã sản phẩm dự kiến trên Google Play: `unlimited_lifetime`, `unlimited_yearly`, `unlimited_monthly`. Chưa tạo, nên hiện giờ bản Android báo `Prices could not be loaded`.
- **Chỉ dùng ID thử nghiệm.** Không tạo sản phẩm bán thật khi chưa được yêu cầu.

## 7. Thư viện

| Việc | Gói | Trạng thái |
|---|---|---|
| State, DI | `flutter_riverpod ^3.5.0` | Quy ước chung |
| Widget Material | `material_ui`, cùng phiên bản `sinh_ton_mini` | Đang dùng |
| Cài đặt | `shared_preferences` | Quy ước chung |
| Quảng cáo | `google_mobile_ads ^9.3.0` | Quy ước chung |
| TIFF, PSD, TGA, ICO, BMP, GIF | `image ^4.12.0` (MIT) | Đã duyệt 25/12/2026 |
| Ghi HEIC | `androidx.heifwriter` | Đã duyệt 25/12/2026 |
| Đọc và ghi EXIF | `androidx.exifinterface` | Đã duyệt 25/12/2026 |
| Thống kê ẩn danh | `posthog_flutter ^6.7.0` | Chủ dự án yêu cầu 27/12/2026; `app` = `converter`, xem `core/analytics` |
| Mua trọn đời và gói tháng, năm | `in_app_purchase` | Đã duyệt 25/12/2026 |

Build bản release cần Java 21 trở lên, đã đặt Java 25 trong `android/gradle/gradle-daemon-jvm.properties`: bước lint của AGP 9.3.1 hỏng với Java 17.

Thư viện ảnh, chọn file, giải mã và ghi file viết bằng Kotlin trong app, gọi qua platform channel. Không dùng `flutter_image_compress`: bản HEIC trên Android làm mất EXIF.

## 8. Kiến trúc

| Feature | Nội dung |
|---|---|
| `picker` | Quyền, lọc theo định dạng, ba đường chọn ảnh |
| `conversion` | Định dạng, luật tên, hàng đợi, kết quả từng ảnh, bộ giải mã và ghi |
| `originals` | Đưa ảnh gốc vào thùng rác |
| `limits` | Giới hạn lô, quảng cáo có thưởng, gói trả phí |
| `settings` | Chất lượng, giữ tên, ngày, vị trí, nơi lưu |

- State nhiều feature cùng dùng (point, gói, cài đặt) nằm trong `<feature>_di.dart`, feature khác được import file này. Không import `data` hay `presentation` của feature khác.
- Mở màn của feature khác bằng tên trong `core/app_routes.dart`; bảng tên và màn nằm ở `app/app.dart`.
- Chữ hiển thị nằm hết trong `core/app_strings.dart`.
- Kotlin làm mọi việc chạm tới file, gọi qua kênh `photo_converter/photos`. Dart chọn bộ giải mã theo byte đầu.

## 9. Màn hình

| Bản vẽ | Nội dung |
|---|---|
| `Main` | Chọn ảnh, chọn thư mục, lô gần nhất |
| `Access` | Giải thích quyền trước khi hệ thống hỏi; `Pick without access` mở bộ chọn của hệ thống |
| `Picker` | Lọc theo định dạng kèm số lượng, chọn tất cả |
| `Selected` | Ảnh đã chọn, JPG, PNG, WebP và `More formats` |
| `Formats` | Toàn bộ định dạng xuất, ẩn loại máy không ghi được |
| `Options` | Chất lượng, tên, ngày, vị trí, nơi lưu |
| `Converting` | Tiến độ, tên ảnh đang làm, Stop |
| `Done`, `Failed` | Kết quả, chia sẻ, ảnh gốc, ảnh lỗi kèm lý do |
| `LimitFirst` | Lô lớn khi còn point nhưng chưa đủ cho cả lô |
| `Limit` | Lô lớn khi hết point |
| `Plans` | Gói trọn đời, năm, tháng; khôi phục giao dịch |

Trạng thái phải có thêm: chưa có lô nào, không có ảnh thuộc định dạng đang lọc, chỉ được cấp một số ảnh, hết dung lượng, bị từ chối quyền.

**Giao diện:** nền `#FFFFFF`, chữ `#17181A`, chữ phụ `#5B5F66`, đường kẻ `#DCDEE2`, nền phụ `#F2F3F5`, nút chính `#FFD21F` với chữ `#17181A`. Font Archivo (OFL), đóng gói trong app. Vùng chạm tối thiểu 48 dp. Phải dùng được khi phóng chữ hệ thống lên 200%.

## 10. Các mốc

| Mốc | Làm | Đạt khi |
|---|---|---|
| 0. Thử rủi ro | App thử, chưa cần đẹp: đổi 200 HEIC sang JPG qua cả ba đường chọn ảnh | Trên máy thật: 200/200 hoặc có lý do rõ cho ảnh lỗi, đúng tên, ngày, chiều, vị trí; không văng; đo thời gian và bộ nhớ cao nhất; đưa được vào thùng rác. Thử thêm chọn thư mục `DCIM` trên thẻ nhớ cắm qua đầu đọc, và so dung lượng Ultra với High |
| 1. Luật | `domain`: định dạng, tên, trùng tên, hàng đợi, giới hạn lô | Unit test qua |
| 2. Định dạng | Đọc và ghi đủ bảng mục 3 | Bộ file mẫu tự tạo, test từng cặp đọc và ghi |
| 3. Màn hình | Đủ các màn mục 9 trừ `Limit` và `Plans` | Đi hết luồng trên máy ảo iPhone với dữ liệu mẫu, sau đó trên máy Android thật |
| 4. Chạy nền | Thông báo, Stop, hết dung lượng, app bị đóng giữa chừng | Không có file dở, không mất ảnh gốc |
| 5. Thu phí | Quảng cáo thử nghiệm, gói trả phí thử nghiệm, màn `Limit` và `Plans` | Đúng mục 6 với ID thử nghiệm |

Mốc 0 không đạt thì dừng, báo kết quả và bàn lại, không làm tiếp mốc 1.

Xong một mốc: `dart format .`, `flutter analyze`, `flutter test`, báo kết quả, nói rõ phần chưa kiểm được, rồi dừng chờ.

**Phải hỏi trước:** đưa lên store, bật quảng cáo thật, chi tiền, xóa code hoặc dữ liệu, thêm thư viện ngoài mục 7.

## 11. Xem giao diện trên máy ảo iPhone

Máy ảo iPhone nhẹ hơn máy ảo Android, nên dùng để xem và bấm thử màn hình. Ở đây app chạy với **dữ liệu mẫu**, không đọc và không đổi ảnh thật.

```bash
flutter build ios --simulator --debug --dart-define=SAMPLE_DATA=true
```

- Dải đỏ `SAMPLE DATA, NOT YOUR PHOTOS` luôn hiện trên cùng. Bấm vào để chọn tình huống: 0, 24 hay 200 ảnh, quyền, ảnh lỗi, hết dung lượng, quảng cáo, cửa hàng, số point.
- Toàn bộ nằm trong `lib/dev/`, chỉ `main.dart` được import. Bản release tắt bằng hằng số nên trình biên dịch bỏ hẳn phần này, kể cả khi lỡ truyền cờ. Kiểm bằng `test/dev/sample_data_boundary_test.dart` và `tool/check_release_apk.sh`.
- Mã iOS lấy thư viện bằng Swift Package Manager, bật riêng trong `pubspec.yaml`, không cần CocoaPods.
- Máy ảo iPhone **không** chứng minh được gì về đọc, ghi ảnh, quyền, chạy nền, thùng rác, quảng cáo và mua hàng trên Android.
- Chỉ chạy một máy ảo và một lệnh build mỗi lúc. Xong mốc thì tắt máy ảo và tiến trình build do mình mở.

### Nếu sau này làm iOS

Luật nghiệp vụ và giao diện dùng lại được, phần gốc phải viết mới bằng Swift: ImageIO để đọc và ghi, PhotoKit cho thư viện, `BGContinuedProcessingTask` (iOS 26 trở lên) để chạy nền. ImageIO không ghi được WebP. Lưu ảnh vào Photos bằng file tạm (`addResource(with:fileURL:options:)`), không dùng bản nhận `data`: trên iOS 26.6 và 26.7 bản `data` làm mất EXIF, nguồn: [Apple Developer Forums](https://developer.apple.com/forums/thread/845667). Chữ nhắc tới Android và Google Play trong `AppStrings` cũng phải đổi.
