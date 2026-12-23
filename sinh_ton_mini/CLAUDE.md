# CLAUDE.md — Sinh tồn mini

Game mobile sinh tồn 2D, màn dọc, mỗi ván 3 phút. Người chơi chỉ điều khiển di chuyển, nhân vật tự bắn. Nền tảng: Android, iOS. Ngôn ngữ giao diện: tiếng Việt.

Bản vẽ nằm trong `docs/blueprint/`: `01` tổng quan game, `02` hệ thống quảng cáo dùng chung, `03`–`09` bảy màn hình. Xem bản vẽ trước khi dựng giao diện. Nếu bản vẽ và file này khác nhau thì theo file này. Tấm `02` là quy tắc chung cho nhiều game; mục 6 mới là phần áp dụng cho game này.

Quy ước kiến trúc và code (Flame, Riverpod, Clean Architecture) nằm ở `../CLAUDE.md`. Đọc file đó trước.

## 1. Quy tắc làm việc

- Làm theo từng mốc ở mục 10. Xong mốc nào chạy `flutter analyze` và `flutter test`, rồi báo lại trước khi sang mốc tiếp.
- Không đoán API. Flame và google_mobile_ads đổi API thường xuyên: kiểm tra mã nguồn gói trong pub cache hoặc tài liệu chính thức.
- Mọi con số gameplay nằm trong `lib/features/gameplay/domain/balance.dart`, không viết cứng trong component.
- Chỉ làm những gì file này mô tả. Muốn thêm tính năng thì hỏi trước.
- Chỉ dùng ad unit thử nghiệm cho đến khi chủ dự án yêu cầu thay.
- Không commit ID quảng cáo thật, keystore hay khóa bí mật.

## 2. Tech stack

| Thành phần | Chọn |
|---|---|
| Flutter | >= 3.41, Dart >= 3.11 |
| Engine | `flame: ^1.38.2` (không dùng bản 2.0.0-dev) |
| Âm thanh | `flame_audio` |
| Quảng cáo | `google_mobile_ads: ^9.3.0` |
| Lưu dữ liệu | `shared_preferences` |
| State, DI | `flutter_riverpod: ^3.5.0`, `flame_riverpod: ^5.5.5` |

Gói chưa ghi phiên bản thì cài bằng `flutter pub add`.

## 3. Cấu trúc thư mục

Theo Clean Architecture ở `../CLAUDE.md`, với các feature:

| Feature | domain | data / presentation |
|---|---|---|
| `gameplay` | `balance.dart`, XP, điểm, chọn nâng cấp | `game/` (FlameGame, components, systems), overlay HUD, nâng cấp, tạm dừng, hồi sinh, kết quả |
| `progression` | xu, kỷ lục, nâng cấp vĩnh viễn | repository lưu bằng `shared_preferences`, màn trang chủ |
| `ads` | `AdPolicy`, interface `AdService` | cài đặt `AdService` bằng `google_mobile_ads`, ID quảng cáo |
| `settings` | nhạc, âm thanh, rung | lưu trữ, màn cài đặt |

## 4. Màn hình

| Màn | Nội dung | Đi tới |
|---|---|---|
| Trang chủ | Tên game, kỷ lục, xu, nút CHƠI, 2 nâng cấp vĩnh viễn, Cài đặt | Đang chơi, Cài đặt |
| Đang chơi | Thanh máu (đỏ), thanh XP (xanh), "Máu · Cấp · Hạ", đồng hồ đếm ngược, nút tạm dừng 44x44, cần ảo góc trái dưới | Nâng cấp, Tạm dừng, Hồi sinh, Kết quả |
| Chọn nâng cấp | Game dừng. 3 thẻ ghi tên và cấp; nút xem video đổi lựa chọn | Đang chơi |
| Tạm dừng | Tiếp tục, Cài đặt, Bỏ ván | Đang chơi, Cài đặt, Kết quả |
| Hồi sinh | Thời gian đã trụ; nút xem video hồi sinh; "Không, xem kết quả" | Đang chơi, Kết quả |
| Kết quả | Điểm, thời gian, số quái hạ, xu; xem video x2 xu; Chơi lại; Trang chủ | Đang chơi, Trang chủ |
| Cài đặt | Nhạc, Âm thanh, Rung, Quyền riêng tư quảng cáo, quay lại | Màn trước đó |

Đang chơi, Chọn nâng cấp, Tạm dừng, Hồi sinh, Kết quả dùng `overlays` của `GameWidget`. Cài đặt mở từ Tạm dừng phải quay về đúng ván đang dở.

**Theme:** nền `#14162B`, thẻ `#232645`, viền `#5B6097`, chính `#FFD60A`, nguy hiểm `#FB7185`, XP `#38BDF8`, chữ `#F4F5FF`. Bo góc 14.

**Hình ảnh bản đầu:** vẽ bằng Canvas, chưa cần sprite. Người chơi là hình tròn vàng có mắt; Slime là vòm xanh `#4ADE80`; Dơi tím `#C084FC`; Khổng lồ là vuông bo góc hồng.

## 5. Gameplay

Số liệu là giá trị khởi đầu, sẽ chỉnh sau khi chơi thử. Đơn vị: pixel logic.

- Sân đấu 1600x1600, camera bám người chơi, không đi ra ngoài biên.
- **Người chơi:** máu 100, tốc độ 140/s, bán kính hút XP 60. Trúng đòn thì bất tử 0,5 s.
- **Vũ khí:** tự bắn địch gần nhất trong tầm 220, mỗi 0,8 s, sát thương 10, đạn 420/s.

| Địch | Xuất hiện từ | Máu | Tốc độ | Sát thương | XP |
|---|---|---|---|---|---|
| Slime | 0:00 | 20 | 60 | 10 | 1 |
| Dơi | 1:00 | 12 | 110 | 8 | 1 |
| Khổng lồ | 2:00 | 80 | 40 | 20 | 5 |

(Mốc thời gian tính từ lúc bắt đầu ván; đồng hồ trên HUD đếm ngược từ 3:00.)

- Sinh địch ngoài vùng nhìn của camera, khoảng cách giữa hai lần giảm đều từ 1,2 s xuống 0,5 s. Tối đa 80 địch cùng lúc.
- **Thắng:** còn sống khi hết 180 s. **Thua:** máu về 0.
- **XP lên cấp:** từ cấp n lên n+1 cần `5 + (n - 1) * 4`.
- **Điểm:** `số quái hạ * 10 + số giây sống * 5`.
- **Xu:** `floor(điểm / 50)`.

**Nâng cấp trong ván** (mỗi loại tối đa 5 cấp, riêng Đạn thêm tối đa 2; chọn ngẫu nhiên 3 loại chưa đầy, không trùng):

| Nâng cấp | Mỗi cấp |
|---|---|
| Sát thương | +25% sát thương gốc |
| Tốc độ bắn | +15% số phát mỗi giây |
| Tốc độ chạy | +10% |
| Máu tối đa | +20 và hồi 20 |
| Đạn thêm | +1 viên mỗi phát |
| Hút XP | +30% bán kính |

Còn dưới 3 loại thì hiện đúng số còn lại; hết sạch thì không mở màn chọn.

**Nâng cấp vĩnh viễn:** Máu +10 và Sát thương +2 mỗi cấp, tối đa 5 cấp. Giá cấp k là `50 * k` xu.

## 6. Quảng cáo

Mọi lời gọi plugin đi qua `AdService`; mọi quyết định "có được hiện không" nằm trong `AdPolicy` (thuần Dart, nhận thời gian từ ngoài vào).

### Có thưởng (người chơi tự bấm)

| Vị trí | Phần thưởng | Giới hạn |
|---|---|---|
| Hồi sinh | 50% máu, đẩy địch ra khỏi bán kính 200, bất tử 2 s | 1 lần/ván |
| Chọn nâng cấp | Đổi 3 lựa chọn | 1 lần/ván |
| Kết quả | x2 xu của ván | 1 lần/ván |

- Nút phải ghi rõ phần thưởng. Chỉ trao trong `onUserEarnedReward`, mỗi quảng cáo trao đúng một lần.
- Quảng cáo chưa tải được thì ẩn nút. Người chơi đóng sớm thì không trao, không trách móc.
- Đã hồi sinh rồi mà thua tiếp thì vào thẳng Kết quả.
- Phần thưởng chỉ dùng trong game, không quy đổi ra tiền, quà hay hàng hóa.

### Xen kẽ (interstitial)

Hiện khi người chơi rời màn Kết quả (bấm Chơi lại hoặc Trang chủ), nếu thỏa **tất cả**:
- đã hoàn tất ít nhất 3 ván (bỏ qua 2 ván đầu);
- đã qua ít nhất 2 ván kể từ lần hiện trước;
- cách quảng cáo toàn màn hình gần nhất (cả hai loại) ít nhất 60 s;
- ván vừa rồi không xem quảng cáo có thưởng.

"Bỏ ván" không tính là ván hoàn tất. Không hiện lúc mở app, thoát app hay đang chơi. Quảng cáo chưa sẵn sàng thì đi tiếp ngay, không bắt chờ.

### Vòng đời

- Tải sẵn khi khởi động và sau mỗi lần hiện; tải lỗi thì thử lại với thời gian chờ tăng dần.
- Trước khi hiện: `pauseEngine()`, dừng nhạc. Khi đóng hoặc lỗi: khôi phục đúng trạng thái trước đó (đang ở màn chọn nâng cấp thì game vẫn dừng).
- `dispose()` quảng cáo sau khi đóng.
- Xin đồng ý bằng UMP (`ConsentInformation`) trước khi tải quảng cáo; Cài đặt mở lại được lựa chọn khi SDK yêu cầu. iOS cần khai báo ATT nếu dùng định danh quảng cáo.

### ID thử nghiệm

| | Android | iOS |
|---|---|---|
| Rewarded | `ca-app-pub-3940256099942544/5224354917` | `ca-app-pub-3940256099942544/1712485313` |
| Interstitial | `ca-app-pub-3940256099942544/1033173712` | `ca-app-pub-3940256099942544/4411468910` |

App ID mẫu trong `AndroidManifest.xml` và `Info.plist`, cùng yêu cầu phiên bản hệ điều hành: lấy theo trang quick-start của AdMob cho Flutter.

## 7. Lưu dữ liệu

Kỷ lục, xu, cấp nâng cấp vĩnh viễn, số ván đã hoàn tất, ván hiện quảng cáo gần nhất, cài đặt. Đọc lỗi hoặc thiếu thì dùng mặc định, không crash.

## 8. Hiệu năng

- Mục tiêu 60 FPS với 80 địch trên máy Android tầm trung.
- Dùng object pool cho đạn, địch, viên XP.
- Bật `HasCollisionDetection` với hitbox hình tròn; địch không va chạm với nhau.
- Không tạo `Paint`, `Vector2` mới trong mỗi frame nếu tái dùng được.

## 9. Kiểm thử bắt buộc

- XP, điểm, xu, giá nâng cấp.
- Chọn nâng cấp: không trùng, không chọn loại đã đầy.
- `AdPolicy`: từng điều kiện ở mục 6, cả trường hợp biên 60 s và 2 ván.
- Không trao thưởng hai lần; nút x2 và hồi sinh chỉ dùng một lần.
- Tạm dừng hoặc app xuống nền thì đồng hồ và spawner đứng yên.

## 10. Các mốc

1. `flutter create . --project-name sinh_ton_mini --platforms android,ios` (giữ nguyên `CLAUDE.md` và `docs/`), cấu trúc thư mục, theme, điều hướng giữa các màn (dữ liệu giả).
2. Di chuyển bằng `JoystickComponent`, camera, sân đấu.
3. Địch đuổi theo, tự bắn, va chạm, máu.
4. XP, lên cấp, 6 nâng cấp.
5. Thắng/thua, điểm, xu, lưu dữ liệu, nâng cấp vĩnh viễn.
6. `AdService`, `AdPolicy`, consent, ID thử nghiệm.
7. Âm thanh, rung, đo hiệu năng trên máy thật.

**Một mốc xong khi:** chạy được trên máy hoặc giả lập, `flutter analyze` không lỗi, test qua, và đã nói rõ phần nào chưa kiểm được.

## Ngoài phạm vi bản đầu

Đăng nhập, backend, bảng xếp hạng online, mua trong app, trùm cuối, nhiều nhân vật, nhiều bản đồ.
