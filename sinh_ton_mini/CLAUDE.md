# CLAUDE.md — Sinh tồn mini

Game mobile sinh tồn 2D, màn dọc, theo hướng Brotato: mỗi ván 10 đợt quái (gần 7 phút), giữa các đợt chọn nâng cấp và vào cửa hàng. Người chơi chỉ điều khiển di chuyển, vũ khí tự bắn. Nền tảng: Android, iOS. Ngôn ngữ giao diện: tiếng Việt. Tên gói trên cả hai nền tảng: `com.renolation.sinhton`.

**Trạng thái:** code đã theo luật bản 2 (đợt quái) mô tả trong file này. Chế độ Phiêu lưu (mục 11) đã làm phần lớn: cấu trúc 5 bản đồ × 10 màn, mở khoá bản đồ, +10 ngọc qua màn, màn Chọn bản đồ, thẻ "Mở bản đồ mới", 4 quái riêng (dữ liệu + hành vi), hình phong cách Việt Nam cho quái/nhân vật/trùm/nền. Còn lại: cân chỉnh số liệu sau khi chơi thử. Checkpoint lưu giữa màn, màn "Qua màn" và "Xong map" đã xong. Mỗi trùm đã có chiêu riêng (Ốc Bươu nhảy dậm; Sầu Riêng thả trái nổ; Xe Buýt lao có vệt đỏ; Thuồng Luồng cầu nước lớn dần; Chằn Tinh quét lửa).

Bản vẽ bản 2 nằm trên canvas thiết kế, trang "Sinh tồn mini · Đợt quái"; chưa xuất ảnh ra `docs/blueprint/`. Ảnh đang có trong `docs/blueprint/` là bản 1: `01` tổng quan, `02` hệ thống quảng cáo dùng chung, `03`–`09` bảy màn hình, `10` Kho skin, `11` danh sách 10 skin, `12` Trang chủ, `13` Kết quả. Chỉ dùng chúng cho phần bản 2 không đổi: theme, Trang chủ, Tạm dừng, Cài đặt, hình nhân vật. Nếu bản vẽ và file này khác nhau thì theo file này.

Biểu tượng app: Gà Chọi đội nón lá trên nền tia đỏ; ảnh gốc là các SVG trong `tool/icon/`, sửa xong chạy `tool/generate_icons.sh` để tạo lại mọi cỡ cho Android và iOS.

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
| Thống kê ẩn danh | `posthog_flutter: ^6.7.0`, thuộc tính `app` = `survival`, xem `core/analytics` |
| Lưu dữ liệu | `shared_preferences` |
| State, DI | `flutter_riverpod: ^3.5.0`, `flame_riverpod: ^5.5.5` |

Gói chưa ghi phiên bản thì cài bằng `flutter pub add`.

## 3. Cấu trúc thư mục

Theo Clean Architecture ở `../CLAUDE.md`, với các feature:

| Feature | domain | data / presentation |
|---|---|---|
| `gameplay` | `balance.dart`, đợt quái, ngọc và cấp trong ván, chỉ số, vũ khí, đồ, cửa hàng, tỉ lệ ra bậc, điểm | `game/` (FlameGame, components, systems), overlay HUD, Lên cấp, Cửa hàng, Chỉ số và đồ, Tỉ lệ nhận, Tạm dừng, Hồi sinh, Kết quả, màn Chọn vũ khí đầu |
| `progression` | xu, kỷ lục, nâng cấp vĩnh viễn, Level người chơi, nhân vật | repository lưu bằng `shared_preferences`, màn Trang chủ, Chọn nhân vật |
| `ads` | `AdPolicy`, interface `AdService` | cài đặt `AdService` bằng `google_mobile_ads`, ID quảng cáo |
| `settings` | nhạc, âm thanh, rung | lưu trữ, màn cài đặt |

## 4. Màn hình

| Màn | Nội dung | Đi tới |
|---|---|---|
| Trang chủ | Tên game, Level, kỷ lục, xu, nhân vật đang dùng, nút CHƠI, 2 nâng cấp vĩnh viễn, Cài đặt | Chọn nhân vật, Cài đặt |
| Chọn nhân vật | Xem trước, điểm mạnh, điểm yếu, lưới 10 nhân vật kèm Level mở | Chọn vũ khí đầu |
| Chọn vũ khí đầu | 6 vũ khí Bậc I: nhóm, mô tả, sát thương, nhịp bắn | Đang chơi (đợt 1) |
| Đang chơi | Thanh máu, số ngọc, đồng hồ đếm ngược của đợt, "Đợt n / 10", nút tạm dừng 44x44, cần ảo góc trái dưới; đợt 10 thêm thanh máu trùm | Lên cấp, Cửa hàng, Tạm dừng, Hồi sinh, Kết quả |
| Lên cấp | 4 thẻ nâng cấp, số lượt còn lại, nút video đổi 4 lựa chọn, link "Có thể nhận được gì?" | Cửa hàng, Tỉ lệ nhận |
| Cửa hàng | Số ngọc, 4 món (mua, giữ), đổi bằng ngọc, đổi bằng video, video nhận 35 ngọc, 6 ô vũ khí để ghép và bán | Đợt kế tiếp, Tỉ lệ nhận, Chỉ số và đồ |
| Tỉ lệ nhận | 2 tab: Nâng cấp (theo cấp) và Cửa hàng (theo đợt), kèm danh sách mọi thứ có thể ra | Màn trước đó |
| Chỉ số và đồ | 12 chỉ số, thưởng bộ vũ khí, đồ đang mang | Cửa hàng |
| Tạm dừng | Tiếp tục, Cài đặt, Bỏ ván | Đang chơi, Cài đặt, Kết quả |
| Hồi sinh | Đợt đang chơi; nút video hồi sinh; "Không, xem kết quả" | Đang chơi, Kết quả |
| Kết quả | Tiêu đề và một dòng cho biết ván kết thúc vì sao; điểm, đợt đạt được, số quái hạ, xu, XP nhận và Level, vũ khí cuối ván; thẻ "Mở nhân vật mới" nếu có; video thêm 20 xu; Chơi lại; Trang chủ | Chọn nhân vật, Trang chủ |
| Cài đặt | Nhạc, Âm thanh, Rung, Quyền riêng tư quảng cáo, Giấy phép mã nguồn mở (màn có sẵn của Flutter), quay lại | Màn trước đó |

Các màn mở trong ván (từ Lên cấp đến Kết quả) dùng `overlays` của `GameWidget`. Cài đặt mở từ Tạm dừng phải quay về đúng ván đang dở.

**Theme:** nền `#14162B`, thẻ `#232645`, viền `#5B6097`, chính `#FFD60A`, nguy hiểm `#FB7185`, XP `#38BDF8`, chữ `#F4F5FF`. Bo góc 14.

**Màu bậc:** Bậc I `#A9AEDB`, II `#38BDF8`, III `#C084FC`, IV `#FFD60A`. Luôn ghi kèm chữ "Bậc I–IV", không chỉ dựa vào màu. Nút xem video nền `#1F3A2E`, viền `#4ADE80`.

**Hình ảnh:** người chơi dùng ảnh PNG theo nhân vật (mục 5, Nhân vật). Quái và đạn của quái dùng ảnh PNG trong `assets/enemies/` (mục 5, Quái bắn đạn). Ngọc, vũ khí và đồ vẽ bằng Canvas theo bản vẽ.

## 5. Gameplay

Số liệu là giá trị khởi đầu, sẽ chỉnh sau khi chơi thử. Đơn vị: pixel logic.

- Sân đấu 1600x1600, camera bám người chơi, không đi ra ngoài biên.
- **Người chơi:** máu 100, tốc độ 140/s, bán kính hút ngọc 70. Trúng đòn thì bất tử 0,5 s.
- **Vòng chơi:** đợt quái → Lên cấp (nếu có lượt) → Cửa hàng → đợt kế tiếp. Đầu mỗi đợt hồi đầy máu.
- **Hết đợt** khi đồng hồ về 0: quái và đạn còn lại biến mất, ngọc còn trên sân cũng biến mất (không tự bay về); 5 giây cuối đợt ngọc nhấp nháy để nhắc. Riêng đợt 10 xem mục Trùm.
- **Rời app giữa đợt** thì khi quay lại gặp màn Tạm dừng, trận đứng yên. Đang ở màn khác trong ván thì giữ nguyên màn đó. Quảng cáo hoặc bảng xin đồng ý che app thì không tính là rời app: đóng xong trở lại đúng trạng thái trước đó.
- **Thắng:** hạ Vua Slime ở đợt 10. **Thua:** máu về 0 mà không hồi sinh, hoặc hết 60 s của đợt 10 mà chưa hạ được trùm.

**Tiêu đề màn Kết quả**

| Kết thúc | Tiêu đề | Dòng dưới | Màu |
|---|---|---|---|
| Hạ trùm | CHIẾN THẮNG! | Bạn đã hạ Vua Slime | `#FFD60A` |
| Hết máu, không hồi sinh | GỤC NGÃ | Bạn dừng ở đợt n / 10 | `#FB7185` |
| Hết giờ đợt 10 | HẾT GIỜ | Vua Slime vẫn còn sống | `#FB7185` |
| Bỏ ván | KẾT THÚC | Bạn đã bỏ ván ở đợt n / 10 | `#F4F5FF` |

### Đợt quái

| Đợt | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| Dài (s) | 20 | 25 | 30 | 35 | 40 | 45 | 45 | 50 | 50 | 60 |
| Mới | Slime | đông hơn | Slime bắn | Dơi | Dơi bắn | Khổng lồ | Khổng lồ bắn | cả ba | dồn dập | Vua Slime |

| Địch | Từ đợt | Máu | Tốc độ | Sát thương | Ngọc |
|---|---|---|---|---|---|
| Slime | 1 | 20 | 60 | 10 | 2 |
| Dơi | 4 | 12 | 110 | 8 | 2 |
| Khổng lồ | 6 | 80 | 40 | 20 | 8 |

- Mỗi đợt sau đợt 1: máu quái +20%, sát thương quái (thân và đạn) +8% so với gốc.
- Sinh địch ngoài vùng nhìn của camera; khoảng cách giữa hai lần giảm đều từ 1,2 s ở đợt 1 xuống 0,5 s ở đợt 9. Tối đa 80 địch cùng lúc.

**Trùm Vua Slime (đợt 10):** máu 4500 (không nhân theo đợt), tốc độ 35, bán kính 60, chạm thân 25 sát thương. Mỗi 3 s bắn 8 viên nhớt tỏa tròn, mỗi viên 12. Mỗi 6 s nhảy tới chỗ người chơi: hiện vòng đỏ bán kính 62 trong 1 s rồi dậm xuống, 30 sát thương. Slime thường sinh thêm mỗi 2 s. Đạn trùm: tốc độ 130, bán kính 7, bay tối đa 320 như đạn Slime. Hạ trùm thì thắng ngay. Hết 60 s mà trùm còn sống thì thua, vào thẳng Kết quả, không mời hồi sinh vì hết giờ. Hồi sinh trong đợt 10 không cộng thêm giờ và không hồi máu cho trùm.

### Ngọc và cấp trong ván

- Ngọc rơi từ quái, vừa là XP vừa là tiền trong cửa hàng. Tiêu ngọc không làm giảm XP. Ngọc từ video chỉ là tiền, không cộng XP.
- Từ cấp n lên n+1 cần `8 + (n - 1) * 6` XP. Lên cấp giữa đợt không dừng game: mỗi cấp tích một lượt chọn, dùng ở màn Lên cấp sau khi hết đợt.
- Ngọc, cấp, chỉ số, vũ khí và đồ mất khi hết ván. **Xu** là tiền giữ lại giữa các ván, không dùng trong cửa hàng.

### Nâng cấp

Mỗi lượt hiện 4 thẻ khác loại. 12 loại có tỉ lệ ra như nhau; loại đã chạm giới hạn thì không ra nữa. Chỉ sang Cửa hàng khi đã dùng hết lượt.

| Nhóm | Nâng cấp | Tác dụng | I | II | III | IV | Giới hạn |
|---|---|---|---|---|---|---|---|
| Sống sót | Máu tối đa | | +10 | +15 | +20 | +30 | |
| | Hồi máu | máu hồi mỗi 5 s | +1 | +2 | +3 | +4 | |
| | Giáp | mỗi điểm giảm 3% sát thương nhận | +1 | +2 | +3 | +4 | 20 |
| | Né đòn | cơ hội không mất máu; né được vẫn bất tử 0,5 s | +2% | +3% | +4% | +6% | 40% |
| | Hút máu | cơ hội hồi 1 máu mỗi lần bắn trúng | +1% | +2% | +3% | +4% | 15% |
| Tấn công | Sát thương | mọi vũ khí | +5% | +8% | +12% | +18% | |
| | Tốc độ bắn | mọi vũ khí | +5% | +8% | +12% | +18% | |
| | Chí mạng | cơ hội x2 sát thương | +3% | +5% | +7% | +10% | 60% |
| | Tầm bắn | mọi vũ khí | +5% | +8% | +12% | +16% | |
| Tiện ích | Tốc độ chạy | | +3% | +5% | +7% | +10% | +50% |
| | Tầm hút ngọc | | +15% | +25% | +35% | +50% | |
| | Thêm ngọc | số ngọc nhặt được | +5% | +8% | +12% | +18% | |

Các phần trăm cùng loại cộng với nhau rồi mới nhân vào giá trị gốc. Phần lẻ của Thêm ngọc được cộng dồn, không làm tròn mất.

**Tỉ lệ bậc theo cấp trong ván** (mỗi thẻ quay riêng, theo cấp của lượt đang chọn):

| Cấp | Bậc I | Bậc II | Bậc III | Bậc IV |
|---|---|---|---|---|
| 1–3 | 100% | 0% | 0% | 0% |
| 4–6 | 80% | 20% | 0% | 0% |
| 7–10 | 60% | 30% | 10% | 0% |
| 11–15 | 45% | 34% | 17% | 4% |
| 16 trở lên | 35% | 35% | 22% | 8% |

Cấp 5, 10, 15, 20: nếu cả 4 thẻ đều Bậc I thì một thẻ được nâng lên Bậc II. Đổi bằng video dùng đúng tỉ lệ này.

### Vũ khí

Mang tối đa 6, mỗi món tự bắn địch gần nhất trong tầm của nó.

| Vũ khí | Nhóm | Sát thương | Nhịp | Tầm | Đặc điểm | Giá |
|---|---|---|---|---|---|---|
| Súng lục | Súng | 12 | 1,0 s | 220 | bắn thẳng | 27 |
| Súng hoa cải | Súng | 6 x 4 viên | 1,5 s | 150 | xòe rộng | 32 |
| Nỏ tre | Ném | 18 | 1,4 s | 280 | xuyên 2 quái | 34 |
| Phi tiêu | Ném | 7 | 0,55 s | 200 | bắn nhanh | 23 |
| Gậy sét | Phép | 10 | 1,2 s | 210 | sét nhảy sang 2 quái | 36 |
| Kiếm gỗ | Chém | 20 | 1,1 s | 90 | quét ngang, đẩy lùi | 31 |

- Bậc I đến IV: sát thương x1 / x1,5 / x2 / x2,5; giá x1 / x1,8 / x2,6 / x3,4 (làm tròn).
- **Ghép:** hai món cùng loại cùng bậc thành một món bậc cao hơn, tối đa Bậc IV. Mua khi đã đủ 6 ô thì chỉ được nếu có món cùng loại cùng bậc để ghép ngay.
- **Bán:** giữ ô vũ khí để bán, nhận 50% giá của món đó. Không bán được món cuối cùng.
- **Thưởng bộ** theo số món cùng nhóm, mốc 2 / 4 / 6: Súng +5 / 10 / 15% tầm bắn; Ném +3 / 6 / 10% chí mạng; Phép +8 / 16 / 25% sát thương Phép; Chém +1 / 2 / 4 giáp.

### Cửa hàng

- Mỗi lần vào hiện 4 món. Mỗi ô: 50% vũ khí, 50% đồ; trong cùng nhóm tỉ lệ như nhau.
- **Giữ:** món được giữ không mất khi đổi hàng và còn lại ở cửa hàng lần sau.
- **Đổi bằng ngọc:** 7 ngọc, mỗi lần đổi tăng thêm 4, về 7 ở cửa hàng lần sau. Đổi bằng video miễn phí và không làm tăng giá này.

| Vừa xong đợt | Bậc I | Bậc II | Bậc III | Bậc IV |
|---|---|---|---|---|
| 1–2 | 100% | 0% | 0% | 0% |
| 3–4 | 80% | 20% | 0% | 0% |
| 5–7 | 58% | 32% | 10% | 0% |
| 8–9 | 42% | 36% | 18% | 4% |

**Đồ** (không giới hạn số lượng, mua trùng thì cộng dồn; giá theo bậc như vũ khí; bậc II / III / IV nhân điểm cộng x1,5 / x2 / x2,5, điểm trừ giữ nguyên):

| Đồ | Cộng | Trừ | Giá |
|---|---|---|---|
| Bánh mì | +12 máu tối đa | | 25 |
| Ớt hiểm | +10% sát thương | −5 máu tối đa | 32 |
| Dép lào | +8% tốc độ chạy | −1 giáp | 22 |
| Nón lá | +3 giáp | −4% tốc độ chạy | 29 |
| Cà phê sữa | +12% tốc độ bắn | −3 giáp | 34 |
| Nam châm | +30% tầm hút ngọc | | 18 |

### Điểm, xu, nâng cấp vĩnh viễn

- **Điểm:** `số quái hạ * 10 + số giây sống * 5` (không tính thời gian ở Lên cấp và Cửa hàng). **Xu:** `floor(điểm / 50)`.
- **Nâng cấp vĩnh viễn:** Máu +10 và Sát thương +4% mỗi cấp, tối đa 5 cấp. Giá cấp k là `50 * k` xu.

### Quái bắn đạn

Va chạm thân quái giữ như bảng địch ở trên; đạn là đòn thêm.

| Địch | Đạn | Bắn từ | Sát thương | Nhịp | Tầm | Tốc độ đạn | Bán kính đạn |
|---|---|---|---|---|---|---|---|
| Slime | Nhổ nhớt | đợt 3 | 6 | 3,5 s | 180 | 130 | 7 |
| Dơi | Sóng âm | đợt 5 | 5 | 2,8 s | 200 | 190 | 8 |
| Khổng lồ | Ném đá lửa | đợt 7 | 14 | 4,0 s | 260 | 110 | 12 |

- Chỉ bắn khi người chơi trong tầm. Quái đứng yên lấy đà 0,4 s (hình đang bắn) rồi bắn thẳng về vị trí người chơi lúc bắn; đạn không đuổi theo. Hết đà mà người chơi đã ra khỏi tầm thì bỏ phát đó.
- Nhịp tính từ phát này tới phát sau. Phát đầu của mỗi con lệch ngẫu nhiên trong một nhịp để không bắn đồng loạt.
- Tối đa 12 viên đạn quái cùng lúc, đủ thì quái chờ. Đạn bay tối đa 320 rồi biến mất, không trúng quái khác, không bị đạn người chơi phá. Đạn của trùm tính riêng, tối đa 16 viên.
- Trúng người chơi thì trừ máu và bất tử 0,5 s như va chạm thân. Đang bất tử thì đạn xuyên qua, viên đó không gây hại nữa.
- Hồi sinh, hết đợt và bắt đầu ván mới thì xóa hết đạn quái.

**Ảnh:** `assets/enemies/<slime|bat|giant>_<idle|shoot|hurt>.png` (400x420) và `<slime|bat|giant>_projectile.png` (208x132, hướng sang phải, xoay theo hướng bay), nền trong suốt. Đạn quái luôn có viền đỏ. Hình `hurt` hiện 0,15 s khi quái trúng đạn.

### Level người chơi

Level người chơi giữ lại giữa các ván, khác với **cấp** trong ván (về 1 mỗi ván mới). Trên giao diện luôn ghi "Level" cho loại này và "Cấp" cho loại trong ván.

- Mỗi ván kết thúc cộng XP người chơi bằng đúng điểm của ván, kể cả "Bỏ ván" (giống xu). Video thêm xu không cộng XP.
- Từ Level n lên n+1 cần `400 + (n - 1) * 200` XP. Một ván có thể lên nhiều Level. Không giới hạn Level.
- Chỉ lưu tổng XP; Level và phần XP dư tính ra từ tổng đó.
- Người chơi cũ chưa có dữ liệu này thì bắt đầu ở Level 1.

### Nhân vật

10 skin cũ nay là 10 nhân vật, mỗi nhân vật có điểm mạnh và điểm yếu cộng vào chỉ số đầu ván. Bán kính va chạm giống nhau. Mở bằng Level, không mua bằng xu và không mở bằng quảng cáo. Giữ nguyên `id`.

| Số | `id` | Nhân vật | Điểm mạnh | Điểm yếu | Mở ở Level |
|---|---|---|---|---|---|
| 1 | `chicken` | Gà Chọi (mặc định) | +10 máu tối đa | không có | 1 |
| 2 | `ninja_cat` | Mèo Cậu Ấm | +15% tốc độ chạy | −15 máu tối đa | 2 |
| 3 | `robot` | Robot Bíp Giao Hàng | +4 giáp | −10% tốc độ chạy | 4 |
| 4 | `witch` | Mina Áo Dài | +25% sát thương Phép | −15% sát thương nhóm khác | 6 |
| 5 | `astronaut` | Bo Trung Thu | +40% tầm hút ngọc | −10% sát thương | 8 |
| 6 | `fire_fox` | Cáo Chín Đuôi | +15% sát thương | −3 giáp | 10 |
| 7 | `penguin` | Pông Bán Phở | quái chậm hơn 8% (trừ trùm) | −10% tốc độ bắn | 12 |
| 8 | `toxic_frog` | Bụp Đầm Sen | hồi 1 máu mỗi 3 s | −20 máu tối đa | 14 |
| 9 | `knight` | Tí Tre Ngà | +30% sát thương Chém | −20% tầm bắn | 17 |
| 10 | `thunder_bunny` | Thỏ Trống Hội | +12% chí mạng | −15 máu tối đa | 20 |

Giáp âm thì tăng sát thương nhận, cũng 3% mỗi điểm.

**Luật**

- Đã mở hay chưa luôn tính từ Level, không lưu danh sách nhân vật đã mở.
- Chỉ dùng được nhân vật đã mở. Chọn nhân vật trước mỗi ván, nhớ lựa chọn lần trước; không đổi giữa ván.
- Bấm vào ô nhân vật bị khóa vẫn xem trước được, nút ghi "Mở ở Level N" và không bấm được.
- Mở nhân vật mới thì màn Kết quả hiện thẻ "Mở nhân vật mới", bấm vào sang Chọn nhân vật. Mở nhiều nhân vật cùng lúc thì hiện nhân vật có Level cao nhất. Không tự đổi nhân vật của người chơi.
- Thẻ đó cũng là một cách rời màn Kết quả, nên áp dụng luật quảng cáo xen kẽ ở mục 6.

**Ảnh:** `assets/skins/<id>_character.png` (380x450) và `assets/skins/<id>_bullet.png` (240x128), nền trong suốt. Khai báo `assets/skins/` trong `pubspec.yaml`.

- Nhân vật vẽ cỡ 54x64 trong trận, tâm ảnh trùng tâm hitbox. Hitbox giữ bán kính 22.
- Đạn vẽ cỡ 45x24, hitbox giữ bán kính 5. Ảnh gốc hướng sang phải, xoay theo hướng bay; riêng phi tiêu tự xoay tròn.
- Ảnh đạn của nhân vật dùng cho vũ khí nhóm Súng; các nhóm khác dùng hình đạn riêng của vũ khí.
- Tải ảnh của nhân vật đang dùng một lần khi vào ván, đạn nhóm Súng trong pool dùng chung ảnh đó.
- Hiệu ứng riêng theo ảnh đạn của nhân vật (nổ lan, làm chậm, đốt, sét lan) và các biểu cảm khác trên bản vẽ chưa làm.

**Trong code:** danh sách nhân vật, Level mở và luật tính Level là Dart thuần ở `progression/domain`; các hằng số XP nằm trong `balance.dart`. `gameplay` đọc nhân vật đang chọn và chỉ số của nhân vật đó qua `progression/domain`.

## 6. Quảng cáo

Mọi lời gọi plugin đi qua `AdService`; mọi quyết định "có được hiện không" nằm trong `AdPolicy` (thuần Dart, nhận thời gian từ ngoài vào).

### Có thưởng (người chơi tự bấm)

| Vị trí | Phần thưởng | Số lần |
|---|---|---|
| Lên cấp | Đổi 4 lựa chọn | Không giới hạn |
| Cửa hàng | Đổi các món không giữ | Không giới hạn |
| Cửa hàng | 35 ngọc | Không giới hạn |
| Hồi sinh | 50% máu, đẩy địch ra khỏi bán kính 200, xóa đạn quái, bất tử 2 s, đợt chạy tiếp | Không giới hạn |
| Kết quả | 20 xu | Không giới hạn |

- Nút phải ghi rõ phần thưởng. Chỉ trao trong `onUserEarnedReward`, mỗi lần xem trao đúng một lần.
- Đang tải video kế tiếp thì nút hiện "Đang tải" và không bấm được; tải lỗi thì ẩn nút tới khi có video. Người chơi đóng sớm thì không trao, không trách móc.
- Phần thưởng ngẫu nhiên (đổi lựa chọn, đổi hàng) phải có link tới màn Tỉ lệ nhận, ghi đủ tỉ lệ và danh sách có thể ra, theo chính sách quảng cáo có thưởng của AdMob. Số trên màn này lấy từ `balance.dart`, không chép tay.
- Không có quảng cáo chen giữa các đợt.
- Phần thưởng chỉ dùng trong game, không quy đổi ra tiền, quà hay hàng hóa.

### Xen kẽ (interstitial)

Hiện khi người chơi rời màn Kết quả (bấm Chơi lại hoặc Trang chủ), nếu thỏa **tất cả**:
- đã hoàn tất ít nhất 3 ván (bỏ qua 2 ván đầu);
- đã qua ít nhất 2 ván kể từ lần hiện trước;
- cách quảng cáo toàn màn hình gần nhất (cả hai loại) ít nhất 60 s;
- ván vừa rồi không xem quảng cáo có thưởng.

"Bỏ ván" không tính là ván hoàn tất. Không hiện ở lần mở app đầu tiên, lúc thoát app hay đang chơi; quay lại app có thể hiện quảng cáo Mở app (bên dưới). Quảng cáo chưa sẵn sàng thì đi tiếp ngay, không bắt chờ.

### Mở app (app open)

Hiện khi người chơi quay lại app, nếu thỏa **tất cả**:
- vừa ở ngoài app ít nhất 30 s;
- đang ở Trang chủ hoặc một màn menu (không trong trận);
- cách quảng cáo toàn màn hình gần nhất (cả hai loại) ít nhất 3 phút.

Không hiện ở lần mở app đầu tiên (chỉ khi quay lại sau khi đã rời). Rời app vì một quảng cáo che lên thì khi quay lại không hiện (dùng chung mốc "quảng cáo toàn màn hình gần nhất" với interstitial, nên vừa xem quảng cáo xong không bị chen thêm). Không bao giờ hiện trong trận. Luật ở `AdPolicy.canShowAppOpen`; vòng đời app bắt ở `SurvivalApp`, cờ đang-trong-trận ở `inMatchProvider`.

### Banner

Banner 320x50 ở đáy Trang chủ, giữ chỗ sẵn để không đẩy nút khi tải xong. Không hiện ở màn chơi hay các màn khác.

### Vòng đời

- Tải sẵn khi khởi động và sau mỗi lần hiện; tải lỗi thì thử lại với thời gian chờ tăng dần.
- Trước khi hiện: `pauseEngine()`, dừng nhạc. Khi đóng hoặc lỗi: khôi phục đúng trạng thái trước đó (đang ở màn Lên cấp hoặc Cửa hàng thì game vẫn dừng).
- `dispose()` quảng cáo sau khi đóng.
- Xin đồng ý bằng UMP (`ConsentInformation`) trước khi tải quảng cáo; Cài đặt mở lại được lựa chọn khi SDK yêu cầu. iOS cần khai báo ATT nếu dùng định danh quảng cáo.

### ID thử nghiệm

| | Android | iOS |
|---|---|---|
| Rewarded | `ca-app-pub-3940256099942544/5224354917` | `ca-app-pub-3940256099942544/1712485313` |
| Interstitial | `ca-app-pub-3940256099942544/1033173712` | `ca-app-pub-3940256099942544/4411468910` |
| Banner | `ca-app-pub-3940256099942544/6300978111` | `ca-app-pub-3940256099942544/2934735716` |
| Mở app | `ca-app-pub-3940256099942544/9257395921` | `ca-app-pub-3940256099942544/5575463023` |

ID thật nằm trong hai file git bỏ qua: `android/ad_ids.local.properties` và `ios/ad_ids.local.xcconfig` (mẫu là file `ad_ids.example.*` cạnh đó). Bản release dùng ID thật và dừng build nếu thiếu; iOS Simulator cũng dùng ID thật khi có file, vì AdMob luôn coi simulator là thiết bị thử. Debug và profile trên máy thật dùng ID thử nghiệm. ID được chọn ở `android/app/build.gradle.kts` và `ios/Flutter/AdIds.xcconfig`, Dart đọc lại qua `AdUnitIds.load()`. Hiện iOS dùng tạm ID của app Android; cần bộ ID iOS riêng nếu phát hành iOS.

Bản đưa lên Play ký bằng khóa ghi trong `android/key.properties` (git bỏ qua, gồm `storeFile`, `storePassword`, `keyAlias`, `keyPassword`). Thiếu file này thì APK release không được ký và build AAB dừng lại. R8 chỉ chạy ở bản release, nên phải mở thử bản release trên Android trước khi phát hành.

App ID mẫu trong `AndroidManifest.xml` và `Info.plist`, cùng yêu cầu phiên bản hệ điều hành: lấy theo trang quick-start của AdMob cho Flutter.

## 7. Lưu dữ liệu

Kỷ lục, xu, cấp nâng cấp vĩnh viễn, tổng XP người chơi, nhân vật đang dùng (lưu bằng cột Số ở bảng Nhân vật), số ván đã hoàn tất, ván hiện quảng cáo gần nhất, cài đặt. Đọc lỗi hoặc thiếu thì dùng mặc định, không crash. Nhân vật đã lưu mà không tồn tại hoặc chưa đủ Level thì dùng Gà Chọi. Không lưu ván đang dở.

## 8. Hiệu năng

- Mục tiêu 60 FPS với 80 địch trên máy Android tầm trung.
- Dùng object pool cho đạn, địch, đạn của quái, ngọc.
- Tối đa 120 viên đạn của người chơi cùng lúc.
- Bật `HasCollisionDetection` với hitbox hình tròn; địch không va chạm với nhau.
- Không tạo `Paint`, `Vector2` mới trong mỗi frame nếu tái dùng được.

## 9. Kiểm thử bắt buộc

- XP, điểm, xu, giá nâng cấp.
- Level người chơi: 0, 399, 400, 999, 1000 XP; lên nhiều Level trong một ván; video thêm xu không đổi XP.
- Nhân vật: khóa ngay trước và mở đúng ở Level yêu cầu; không dùng được nhân vật bị khóa; dữ liệu lưu sai thì về Gà Chọi; chỉ số cộng trừ đúng bảng.
- Đợt: đúng độ dài và loại quái; hết đợt thì dọn quái, đạn và xóa ngọc còn lại (không gom); đợt 10 chỉ thắng khi hạ trùm, hết giờ thì thua và không mời hồi sinh; hồi sinh không đổi đồng hồ và máu trùm.
- Quái bắn đạn: ngoài tầm không bắn; mỗi loại chỉ bắn từ đúng đợt; lấy đà 0,4 s; không quá 12 viên; bay tối đa 320; bất tử thì đạn xuyên qua; hồi sinh và ván mới xóa đạn; tạm dừng thì đạn đứng yên.
- Nâng cấp: 4 thẻ không trùng, bỏ loại đã chạm giới hạn; mỗi bảng tỉ lệ cộng đủ 100%; bảo đảm Bậc II ở cấp 5, 10, 15, 20.
- Cửa hàng: thiếu ngọc không mua được; giữ món qua lần đổi; giá đổi tăng rồi về 4; đủ 6 ô; ghép tới Bậc IV; không bán món cuối.
- `AdPolicy`: từng điều kiện ở mục 6, cả trường hợp biên 60 s và 2 ván.
- Video: xem nhiều lần liên tiếp đều được thưởng, mỗi lần xem trao đúng một lần.
- Tạm dừng hoặc app xuống nền thì đồng hồ và spawner đứng yên; quay lại gặp màn Tạm dừng, trừ khi app bị quảng cáo hoặc bảng xin đồng ý che.

## 10. Các mốc

Mốc 1–15 đã xong. Chưa kiểm được: hiệu năng trên máy thật (mốc 7) và xem trọn một video có thưởng trong bản 2 (mốc 15). Mốc 16: đã chỉnh máu, sát thương quái và máu trùm bằng bot mô phỏng; còn chờ người chơi thật.

1. `flutter create . --project-name sinh_ton_mini --platforms android,ios` (giữ nguyên `CLAUDE.md` và `docs/`), cấu trúc thư mục, theme, điều hướng giữa các màn (dữ liệu giả).
2. Di chuyển bằng `JoystickComponent`, camera, sân đấu.
3. Địch đuổi theo, tự bắn, va chạm, máu.
4. XP, lên cấp, 6 nâng cấp.
5. Thắng/thua, điểm, xu, lưu dữ liệu, nâng cấp vĩnh viễn.
6. `AdService`, `AdPolicy`, consent, ID thử nghiệm.
7. Âm thanh, rung, đo hiệu năng trên máy thật.
8. Level người chơi và skin: luật và lưu trữ, màn Kho skin, ảnh nhân vật và đạn trong trận, Trang chủ và Kết quả.
9. Quái bắn đạn: hình quái và đạn, nhịp bắn, giới hạn số đạn.
10. Luật thuần Dart của bản 2: đợt, ngọc, chỉ số, nâng cấp và tỉ lệ, vũ khí, đồ, cửa hàng, kèm test.
11. Trận đấu theo đợt: 6 vũ khí tự bắn, ngọc, quái theo đợt, HUD mới. Tạm dùng Súng lục và màn chọn nâng cấp cũ.
12. Màn Lên cấp, Cửa hàng, Chỉ số và đồ, Tỉ lệ nhận. Kèm video đổi lựa chọn, đổi hàng, nhận 20 ngọc.
13. Chọn nhân vật có chỉ số, Chọn vũ khí đầu, Kết quả mới.
14. Trùm Vua Slime.
15. Video có thưởng không giới hạn ở Hồi sinh và Kết quả; rà lại cả 5 vị trí.
16. Chơi thử và chỉnh số liệu.

**Một mốc xong khi:** chạy được trên máy hoặc giả lập, `flutter analyze` không lỗi, test qua, và đã nói rõ phần nào chưa kiểm được.

## 11. Chế độ Phiêu lưu (đang làm)

Mở rộng từ chế độ đợt quái: gộp các màn thành bản đồ. Thiết kế nằm trên canvas, trang "Sinh tồn mini · Phiêu lưu". Nếu canvas và file này khác nhau thì theo file này.

**Cấu trúc:** 5 bản đồ, mỗi bản đồ 10 màn. Một màn là một đợt quái như hiện nay; màn 10 là trùm của bản đồ. Hạ trùm màn 10 thì mở bản đồ kế. Bản đồ đã mở chơi lại bất cứ lúc nào.

**Giữ và mất:**
- Vũ khí, đồ, ngọc, cấp trong ván: giữ suốt 10 màn của một bản đồ; sang bản đồ mới bắt đầu lại từ đầu.
- Xu, Level người chơi, nhân vật, nâng cấp vĩnh viễn: giữ mãi như cũ.
- Qua mỗi màn game tự lưu; thoát ra vào lại thì chơi tiếp từ màn đang dở (checkpoint theo màn). *(đã code)*
- Hết máu mà không hồi sinh: chơi lại từ màn 1 của bản đồ đó. *(đã code)*

**Ngọc (đã đổi trong `balance.dart`):**
- Hết màn, ngọc còn trên sân biến mất; 5 giây cuối màn ngọc nhấp nháy để nhắc. *(đã code)*
- Ốc Bươu, Muỗi rơi 2 ngọc; Trâu Điên 8; quái riêng của bản đồ 2–5 rơi 4; trùm không rơi.
- Thưởng qua màn: +10 ngọc, chỉ dùng mua hàng, không cộng XP. *(đã code)*
- Tầm hút ngọc gốc 70; XP lên cấp `8 + (n-1)*6`; đổi hàng bắt đầu 7, mỗi lần +4; video nhận 35 ngọc. *(đã code)*

**Giá món Bậc I (đã đổi trong `balance.dart`, hệ số theo bậc giữ nguyên):** Súng lục 27, Súng hoa cải 32, Nỏ tre 34, Phi tiêu 23, Gậy sét 36, Kiếm gỗ 31; Bánh mì 25, Ớt hiểm 32, Dép lào 22, Nón lá 29, Cà phê sữa 34, Nam châm 18.

**Joystick (đã code):** cần ảo nổi, idle mờ ở góc phải dưới; chạm đâu thì tâm cần hiện ở đó, kéo để chạy, nhấc tay cần về góc phải; thanh máu, đồng hồ và nút tạm dừng không nhận cần; chỉ ngón đầu điều khiển; chạm sát mép thì cần lùi vào vừa đủ.

**Quái chung cả 5 bản đồ:** Ốc Bươu (thay Slime), Muỗi (thay Dơi), Trâu Điên (thay Khổng lồ) — đổi tên và hình, chỉ số giữ như bảng đợt quái ở mục 5. Từ màn 3, mỗi bản đồ 2–5 thêm một quái riêng.

**Bản đồ, quái riêng và trùm** (hệ số nhân vào máu và sát thương mọi quái của bản đồ; máu trùm cố định):

| Bản đồ | Tên | Quái riêng (từ màn 3) | Trùm | Máu quái × | Sát thương × | Máu trùm |
|---|---|---|---|---|---|---|
| 1 | Đồng Lúa | (không) | Vua Ốc Bươu — nhảy dậm + 8 viên nhớt | 1,0 | 1,0 | 4.500 |
| 2 | Vườn Sầu Riêng | Sầu Riêng Nổ — tới gần rồi nổ, để mùi 2 s | Vua Sầu Riêng — thả 5 trái con sắp nổ | 1,1 | 1,08 | 5.200 |
| 3 | Phố Cổ Tan Tầm | Xe Máy Điên — rồ ga rồi lao thẳng | Xe Buýt Số 0 — lao 3 lần, vệt đỏ báo trước | 1,2 | 1,16 | 6.000 |
| 4 | Vịnh Đảo Đá | Sứa Độc — bắn nọc, trúng thì chậm 30% trong 1,5 s | Thuồng Luồng — phun cầu nước lớn dần ngang sân | 1,3 | 1,24 | 6.800 |
| 5 | Rừng Chằn Tinh | Ma Trơi — để vệt lửa xanh cháy 3 s | Chằn Tinh — phun lửa từng phần sân | 1,4 | 1,32 | 7.600 |

**Màn hình mới:** Chọn bản đồ *(đã code)*; thẻ "Mở bản đồ mới" ở Kết quả *(đã code)*. Màn "Qua màn" (sau màn 1–9) và "Xong map" (sau trùm màn 10) *(đã code)*: xong màn thường dừng ở màn Qua màn báo ngọc nhặt/thưởng/bỏ lại/lượt nâng cấp rồi mới sang Lên cấp hoặc Cửa hàng; hạ trùm hiện màn Xong map (bản đồ mới mở, xu, XP, video +20 xu, nút Sang map) thay cho màn Kết quả thắng. Cửa hàng dùng giá mới *(đã code)*.

**Đã xong trong chế độ này:** cân bằng ngọc/giá; joystick nổi; bỏ tự thu ngọc kèm nhấp nháy; cấu trúc 5 bản đồ × 10 màn; mở khoá bản đồ (lưu `progress.unlocked_maps`); +10 ngọc thưởng qua màn; màn Chọn bản đồ; thẻ "Mở bản đồ mới"; tên trùm theo bản đồ; 4 quái riêng (dữ liệu, sinh từ màn 3, và hành vi: Sầu Riêng nổ + để mùi, Xe Máy lao, Sứa làm chậm, Ma Trơi để vệt lửa); hình phong cách Việt Nam cho quái, 10 nhân vật, 5 trùm (vương miện vẽ sẵn trong ảnh, bỏ vẽ tay), nền sân lát theo bản đồ và cảnh ở màn Chọn bản đồ.

**Chiêu trùm riêng (đã code):** Vua Ốc Bươu nhảy dậm + bắn tỏa (giữ nguyên); Vua Sầu Riêng thả vòng trái nổ, nổ ra mùi; Xe Buýt Số 0 lao 3 lần, mỗi lần có vệt đỏ báo trước; Thuồng Luồng phun cầu nước lớn dần bay ngang; Chằn Tinh quét lửa thành dải vùng theo cung. Tất cả có test (`boss_behavior_test.dart`). Số liệu chiêu nằm trong `balance.dart`, chưa cân bằng bằng chơi thử.

**Màn Qua màn / Xong map (đã code):** phase `levelCleared` chèn giữa dọn màn và Lên cấp/Cửa hàng; `RunState` thêm `gemsThisWave`, `gemsLeftBehind`; checkpoint lưu ngay khi qua màn (màn N+1). `FinishedOverlay` chọn Xong map khi thắng, Kết quả thường khi thua/hết giờ/bỏ ván. Code: `presentation/widgets/level_cleared_overlay.dart`, `map_cleared_overlay.dart`.

**Chưa làm:** cân chỉnh số liệu sau khi chơi thử.

**Checkpoint (đã code):** qua mỗi màn tự lưu bản đồ, màn, vũ khí, đồ, ngọc và cấp trong ván vào `shared_preferences` (một chuỗi JSON, khóa `run.checkpoint`). Màn Chọn bản đồ hiện nút "Tiếp tục màn N" khi có ván dở; vào lại chơi từ đầu màn đó, máu đầy, giữ nguyên trang bị. Chết không hồi sinh, thắng bản đồ hay bỏ ván thì xoá bản lưu (bắt đầu lại từ màn 1). Code: `gameplay/domain/entities/checkpoint.dart`, `domain/repositories/checkpoint_repository.dart`, `data/repositories/stored_checkpoint_repository.dart`, cờ `resume_request_provider.dart`; lưu ở `RunNotifier.leaveShop`, xoá ở `_finish`.

**Độ khó (mô hình giải tích, `dart run tool/measure_difficulty.dart`):** tính từ số liệu `balance.dart`, loadout tham chiếu 6 vũ khí Bậc II +40% sát thương trong ván **và mua đủ 6 nâng cấp vĩnh viễn** (+20% sát thương → DPS ≈ 192/s; +5 giáp → giảm 15% sát thương nhận). Chỉ số khó lấy bản đồ 1 = 1,00:

| Bản đồ | Máu quái× | STh× | Máu trùm | Giết trùm (s) | Lề 60s | Chỉ số khó |
|---|---|---|---|---|---|---|
| 1 Đồng Lúa | 1,0 | 1,0 | 4.500 | 23,4 | 2,56x | 1,00 |
| 2 Vườn Sầu Riêng | 1,1 | 1,08 | 5.200 | 27,0 | 2,22x | 1,21 |
| 3 Phố Cổ Tan Tầm | 1,2 | 1,16 | 6.000 | 31,2 | 1,92x | 1,46 |
| 4 Vịnh Đảo Đá | 1,3 | 1,24 | 6.800 | 35,4 | 1,70x | 1,73 |
| 5 Rừng Chằn Tinh | 1,4 | 1,32 | 7.600 | 39,5 | 1,52x | 2,01 |

Khi mua đủ nâng cấp, loadout tham chiếu vẫn hạ được trùm mọi bản đồ trong 60s (lề thấp nhất 1,52x ở bản đồ 5); đường cong độ khó tương đối gần như không đổi so với lúc chưa mua nâng cấp. Mô hình chưa tính chiêu riêng của trùm, kỹ năng 4 quái riêng, né/hồi máu và kỹ năng người chơi, nên các bản đồ sau thực tế khó hơn. Chưa chỉnh số liệu, chờ chơi thử.

## Ngoài phạm vi

Đăng nhập, backend, bảng xếp hạng online, mua trong app, chế độ vô tận, độ khó chọn được.
