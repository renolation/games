# CLAUDE.md: Renolation Music

App nghe nhạc người dùng tự có: file trong máy và nhạc trên máy chủ của họ. Tên app là **Renolation Music** (chốt 25/12/2026); `cloud_music` chỉ là tên thư mục và tên gói Dart. Trong giao diện dùng hằng `AppStrings.appName`.

- Nền tảng: **chỉ phát hành Android**, package `com.renolation.music` (chốt 25/12/2026). Giữ code chạy được trên iOS để thử bằng iOS simulator; bundle id iOS vẫn là `com.example.cloudMusic`, đổi thì mất đăng nhập đang lưu trên simulator.
- Ngôn ngữ giao diện: tiếng Anh.
- Miễn phí. No ads. How to earn money is undecided (chốt 25/12/2026). Không tài khoản riêng, không server riêng của app.

Đọc `../CLAUDE.md` trước để biết quy ước kiến trúc, Riverpod và kiểm thử. File đó viết cho game: app này **không dùng Flame** (bỏ qua mục 5 và các gói Flame), chữ hiển thị là **tiếng Anh**. Khác nhau ở chỗ nào thì theo file này.

Bản vẽ: `docs/blueprint/light/` và `docs/blueprint/dark/`, cùng tên file. Bản vẽ khác file này thì theo file này.

Dấu **[đề xuất]** nghĩa là chủ dự án chưa xác nhận. Hỏi lại trước khi code phần đó.

**Bản 1.1.2 (10) (27/12/2026):** thêm thống kê ẩn danh qua PostHog (`posthog_flutter`, thuộc tính `app` = `music`): mở app, rời app, tên màn hình. Không bao giờ gửi tên bài, album, thư mục, từ khóa tìm kiếm hay địa chỉ server. Xem `lib/core/analytics`.

**Bản 1.1.1 (9) (26/12/2026):** app tự tăng âm lượng, bỏ hẳn hiệu ứng của Android, vì trên HiBy R4 bản 8 cứ kéo `Volume boost` là nhạc im. Tăng âm lượng giờ chạy cả khi bật `High-resolution output`. Trên R4 với FLAC 24/48: kéo mức tăng lúc đang phát nhạc vẫn chạy, tiếng to lên thật (cùng một đoạn: -18,0, -14,2 và -10,4 dBFS ở mức 0, +4, +10), bật tắt `High-resolution output` 20 lần ở +4 dB không lỗi. Chưa thử DSD và 24/96 với mức tăng trên R4.

**Bản 1.1.0 (8) (26/12/2026):** sửa lỗi app tự đóng khi tắt `High-resolution output` lúc đang phát (gặp 2 lần trên HiBy R4 với bản 7), và tắt một nguồn không còn xóa cả hàng đợi. Trên R4 đã bật tắt 66 lần với FLAC 24/48, app không đóng.

**Bản 7 (26/12/2026):** duyệt theo thư mục, nút yêu thích và trộn ở thông báo, ba widget, lời cho nhạc trong máy và LRCLIB (tắt sẵn), bộ chỉnh âm riêng 10 dải chạy cả với 24-bit, cấu hình tai nghe AutoEq, đọc thông tin file DSD thiếu tag. Bản vẽ của các màn mới ở canvas (bản 29 đến 34). Đã thử trên máy ảo Android 17: nâng cấp từ bản 6 giữ quyền, yêu thích và hàng đợi; duyệt thư mục; nhập cấu hình tai nghe; phát 24-bit khi bật bộ chỉnh âm; lời từ file `.lrc`. Trên R4 (Android 12) đã thử: thư mục trên thẻ nhớ thật, tim và trộn ở thông báo, bộ chỉnh âm tốn thêm khoảng 1 đến 6% một nhân, không hụt tiếng. Chưa thử: nghe bằng tai, đọc `.lrc` trên Android 12.

**Trạng thái 26/12/2026:** bản 1.0.0 (6) thêm tiếng ra 24-bit, phát DSD và dòng File, Output trong chi tiết bài. Đã thử trên máy ảo Android: DSD64, 128, 256, DFF, tua, sang bài, bật tắt 24-bit giữa bài, tự về tiếng thường khi máy từ chối. Đã đo trên HiBy R4, xem bảng ở mục 8.

Bản 1.0.0 (4) thêm bộ chỉnh âm, yêu thích, menu bài hát và danh sách tự động. Trên máy ảo Android đã thử: xin quyền, quét nhạc, phát, bộ chỉnh âm, nâng cấp từ bản (3) giữ đủ dữ liệu.

**Trạng thái 25/12/2026:** code đợt 1 đã đủ các màn ở mục 10, gồm lời bài hát và giao diện Đang phát mới (chủ dự án duyệt bản vẽ 25/12/2026). Đã chạy với server Navidrome thật trên iOS simulator. Chưa thử trên điện thoại Android thật: phát nền dài, Bluetooth, cuộc gọi; xem "Đạt khi" ở mục 13.

Chạy thử không cần server thật: `dart run tool/mock_server.dart`, đăng nhập `demo` / `demo`, máy ảo Android dùng địa chỉ `http://10.0.2.2:4533`. Sửa bảng drift thì chạy lại `dart run build_runner build`.

## 1. Mục tiêu và ưu tiên

Người dùng đợt 1: người có sẵn file nhạc trong điện thoại, và người đã có máy chủ Navidrome hoặc Subsonic, muốn một app phát ổn định và dễ nhìn. **Không bắt đăng nhập**: chưa có server thì app hiện nhạc trong máy (chủ dự án chốt 25/12/2026).

Thứ tự ưu tiên khi phải đánh đổi:

1. Nhạc không bị ngắt.
2. Thư viện đủ bài, đúng thứ tự.
3. Nghe offline đúng như đã hứa.
4. Mọi thứ khác.

Lý do: review 1 đến 3 sao của CloudBeats và CloudPlayer chê nhiều nhất là sót bài, phát bị ngắt, tải offline hỏng, sắp xếp album sai.

## 2. Quy tắc làm việc

- Làm từng mốc ở mục 13. Xong một mốc thì chạy `dart format .`, `flutter analyze`, `flutter test`, báo kết quả rồi dừng chờ.
- Không đoán API. Kiểm tra tài liệu chính thức hoặc mã nguồn gói trong pub cache.
- Không thêm tính năng hay thư viện ngoài file này khi chưa hỏi.
- Không ghi mật khẩu, token, salt hay URL có tham số đăng nhập vào log, báo lỗi hoặc file test.
- Không commit địa chỉ và tài khoản server thật. Test dùng dữ liệu giả.

## 3. Phạm vi

| Đợt | Nguồn nhạc | Trạng thái |
|---|---|---|
| 1 | Navidrome, Subsonic (chung một connector) | Đã chốt 23/12/2026 |
| 1 | File trong máy | Chuyển lên đợt 1 ngày 25/12/2026 |
| 2 | Jellyfin, Emby, Plex | Nguồn đã chốt, thứ tự [đề xuất] |
| 3 | Dropbox, pCloud, Box, Google Drive | Nguồn đã chốt, thứ tự [đề xuất] |

**Có trong đợt 1:** nghe nhạc trong máy không cần server, kết nối nhiều server, đồng bộ thư viện, duyệt, tìm kiếm, phát nền, hàng đợi, playlist, tải offline, hẹn giờ tắt, tốc độ phát, theme sáng và tối, lời bài hát (thêm 24/12/2026), bộ chỉnh âm, yêu thích, menu bài hát, danh sách tự động, widget màn hình chính, duyệt theo thư mục, tìm lời trên LRCLIB, cấu hình tai nghe (thêm 26/12/2026).

**Không làm trong đợt 1:** chọn thư mục để quét (app lấy mọi bài hệ thống biết), OAuth, nhập và xuất M3U [đề xuất dời, vì playlist đã nằm trên server], Android Auto, Chromecast, cài âm thanh riêng cho từng thiết bị, chuyển bài chồng tiếng, sửa tag, sửa lời, podcast, video, phát bit-perfect ra DAC.

Không hiện nguồn chưa làm trong giao diện, kể cả dạng "sắp có".

## 4. Tech stack

`environment.sdk: ^3.14.0`, giống `sinh_ton_mini`. Phiên bản dưới đây xem trên pub.dev ngày 23/12/2026.

| Việc | Gói | Trạng thái |
|---|---|---|
| State, DI | `flutter_riverpod ^3.5.0` | Quy ước chung |
| Widget Material | `material_ui`, cùng phiên bản với `sinh_ton_mini` | Đang dùng ở `sinh_ton_mini` |
| Cài đặt đơn giản | `shared_preferences` | Quy ước chung |
| Phát nhạc | `just_audio 0.10.6`, bản riêng ở `packages/just_audio` (Media3 1.6.1) | Đã dùng. Những chỗ đã sửa ghi ở `RENOLATION.md` trong đó |
| Phát nền, màn hình khóa | `audio_service 0.18.19`, bản riêng ở `packages/audio_service` | Đã dùng. Những chỗ đã sửa ghi ở `RENOLATION.md` trong đó |
| Phiên âm thanh, cuộc gọi, rút tai nghe | `audio_session ^0.2.4` | Đã dùng |
| Cơ sở dữ liệu | `drift ^2.36.0` và gói đi kèm theo tài liệu của drift | Đã dùng |
| Lưu mật khẩu, API key | `flutter_secure_storage ^11.2.0` | Đã dùng |
| Trạng thái mạng | `connectivity_plus ^7.3.2` | Đã dùng |
| Gọi HTTP, tính MD5 | `http`, `crypto` | Đã dùng |
| Thư mục lưu file | `path_provider` | Đã dùng |

Chủ dự án duyệt làm app ngày 23/12/2026. `drift_flutter` là gói đi kèm của drift; phiên bản chính xác nằm trong `pubspec.yaml`.

Drift sinh code bằng `build_runner`. Đây là ngoại lệ duy nhất; provider Riverpod vẫn viết tay.

## 5. Kiến trúc

| Feature | domain | data và presentation |
|---|---|---|
| `sources` | `MusicSource`, `ServerSource`, `ServerAccount`, lỗi kết nối | Connector Subsonic, secure storage, màn Kết nối, màn Nguồn |
| `library` | `Track`, `Album`, `Artist`, luật sắp xếp, luật đồng bộ | Bảng drift, màn Thư viện, Album, Tìm kiếm |
| `local_music` | `LocalMusicDevice`, `LocalSource`, trạng thái quyền và công tắc | Kênh gọi sang Kotlin/Swift, màn xin quyền và máy trống, dòng This phone ở màn Nguồn |
| `playback` | Hàng đợi, trộn, lặp, luật chờ mạng, hẹn giờ tắt | `AudioHandler`, `just_audio`, màn Đang phát, Hàng đợi, thanh phát nhỏ |
| `lyrics` | `Lyrics`, dòng đang hát, `LyricsSettings` | Lấy lời từ server và LRCLIB, lưu trong máy, màn chọn nơi tìm lời. Màn Lời nằm ở `playback` |
| `playlists` | `Playlist`, `AutoPlaylist`, luật chọn nhiều bài | Đồng bộ playlist với server, đếm lượt nghe, các màn playlist và danh sách tự động |
| `favourites` | `FavouriteRepository` | Bài của server gửi `star`/`unstar`, lỗi thì trả lại như cũ. Nút tim ở `lib/shared/` |
| `home_widget` | `HomeWidgetState`, nút trên widget | Kênh gọi sang `HomeWidgetPlugin.kt`; `HomeWidgets.kt` vẽ ba widget Player, Cover, Play again |
| `sound` | `EqualizerCurve`, `EqualizerFilter`, `HeadphoneProfile`, `SoundSettings`, `SoundOutput` | Lưu cài đặt, màn Sound, màn cấu hình tai nghe. Bộ lọc chạy ở `packages/just_audio` |
| `downloads` | Trạng thái tải, luật Wi-Fi, luật kiểm tra file | Bộ tải, màn Downloads |
| `settings` | Theme, tùy chọn phát và tải | Lưu trữ, màn Cài đặt |

`lib/shared/` chứa widget và hành động dùng ở nhiều feature (dòng bài hát, ảnh bìa, menu của bài). Ngoại lệ duy nhất của luật "feature không gọi data của nhau": `library/data/track_mapper.dart` được `playlists`, `downloads` và `playback` dùng chung để đọc bảng `tracks`.

Giao diện cho mọi nguồn nhạc là `MusicSource` và `ServerSource` trong `sources/domain/music_source.dart`, Dart thuần.

- `MusicSource` là phần mọi nguồn đều có: lấy thư viện và địa chỉ phát. `ServerSource` thêm ảnh bìa, playlist, lời, ghi nhận đã nghe. Nhạc trong máy là `LocalSource`, xem mục 6b.
- `playback`, `library` và mọi widget không được biết đang dùng Subsonic hay nguồn khác.
- Khóa của mọi bản ghi là cặp `(accountId, remoteId)`. Hai server có thể trùng id.
- Màn hình đọc thư viện từ cơ sở dữ liệu trong máy, không gọi thẳng server.
- Trong hàm bấm nút, đọc thẳng repository (`watchX().first`), không `ref.read(xProvider.future)`: Riverpod tạm dừng provider không ai theo dõi nên lời gọi đó có thể chờ mãi.

## 6. Connector Subsonic

Nguồn: [Navidrome](https://www.navidrome.org/docs/developers/subsonic-api), [OpenSubsonic](https://opensubsonic.github.io/docs/api-reference/), xem ngày 23/12/2026. Navidrome theo Subsonic API 1.16.1 và OpenSubsonic.

**Đăng nhập**

- Mỗi lần gọi gửi `u`, `t`, `s`, `v`, `c`, `f=json`. `t = md5(password + salt)`, chữ thường, UTF-8. `s` là chuỗi ngẫu nhiên ít nhất 6 ký tự, tạo mới mỗi lần gọi.
- Lỗi 41 hoặc 42: server không nhận kiểu token. Nếu server hỗ trợ `apiKeyAuthentication` thì cho nhập API key. Khi dùng `apiKey` thì không gửi `u`, `p`, `t`, `s`.
- Không tự chuyển sang gửi mật khẩu dạng chữ thường.
- `http://` chỉ dùng được sau khi người dùng đọc cảnh báo và đồng ý. Cần cấu hình cho phép ở Android và iOS.
- Chấp nhận địa chỉ có đường dẫn con, ví dụ `https://home.example/music`. Tự bỏ dấu `/` thừa và `/rest`.

**Endpoint dùng ở đợt 1**

| Việc | Endpoint | Lưu ý |
|---|---|---|
| Kiểm tra server | `ping`, `getOpenSubsonicExtensions` | Server cũ có thể không có lệnh thứ hai; coi như không có phần mở rộng |
| Đồng bộ toàn bộ | `search3` với từ khóa rỗng, chia trang | Navidrome trả toàn bộ thư viện |
| Đồng bộ dự phòng | `getAlbumList2` rồi `getAlbum` | Dùng khi server không nhận từ khóa rỗng; tối đa 500 album mỗi trang |
| Ca sĩ | `getArtists` | Navidrome chỉ trả album artist, và báo lỗi 70 khi trống |
| Phát | `stream` với `format=raw` | Trả file gốc. Máy không giải mã được thì xin bản chuyển mã |
| Tải | `stream` với `format=raw` | Không dùng `download` cho album vì trả về ZIP |
| Ảnh bìa | `getCoverArt` | Giới hạn số ảnh tải cùng lúc, có cache |
| Playlist | `getPlaylists`, `getPlaylist`, `createPlaylist`, `updatePlaylist`, `deletePlaylist` | Chỉ chủ playlist hoặc admin sửa được. Smart playlist chỉ đọc |
| Lời bài hát | `getLyricsBySongId`, dự phòng `getLyrics` | Ưu tiên bản có thời gian. Server cũ không có lệnh đầu thì dùng lệnh sau, chỉ có lời thường |
| Yêu thích | `getStarred2`, `star`, `unstar` | Chỉ cho bài hát, không cho album và ca sĩ |
| Ghi nhận đã nghe | `scrobble` | Mặc định tắt, bật trong Cài đặt |

Không dùng: `search` (Navidrome đã bỏ), duyệt theo thư mục (Navidrome chỉ giả lập, nên nút thư mục chỉ có nhạc trong máy).

**Lỗi hiện cho người dùng**

| Tình huống | Chữ hiển thị |
|---|---|
| Không tới được server | `Can't reach this server. Check the address and your connection.` |
| Lỗi 40 | `Wrong user name or password.` |
| Lỗi 20, 30 | `This server version isn't supported.` |
| Lỗi 50 | `Your account can't do this on the server.` |
| Chứng chỉ không hợp lệ | `This server's security certificate isn't trusted.` |

Không cho bỏ qua lỗi chứng chỉ ở đợt 1.

## 6b. Nhạc trong máy

- Mã nguồn cố định `MediaKey.localAccountId`, không có dòng trong bảng `accounts`. `sourceOfProvider` tìm nguồn theo mã, trả null khi công tắc tắt.
- **Chỉ đọc.** Không có lệnh nào ghi hay xóa file của người dùng.
- Android: `LocalMusicPlugin.kt` đọc MediaStore, theo trang 500 bài, ngoài luồng chính. Lấy file có `is_music` và dài từ 30 giây. Cột `album_artist`, `disc_number`, `bitrate`, `generation_modified` cần API 30; `samplerate`, `bits_per_sample` cần API 36.
- Quyền: `READ_MEDIA_AUDIO`, và `READ_EXTERNAL_STORAGE` với `maxSdkVersion 32`. Không xin quyền ảnh, video hay quản lý mọi file.
- Ảnh bìa: Android tự lấy ảnh trong file hoặc cạnh file. Không được thì app tìm `cover`, `folder`, `front` trong thư mục bài hát và thư mục con `Artwork`, bỏ qua file `._*` của macOS. Phần app tự tìm chỉ chạy tới Android 12, vì từ Android 13 cần quyền ảnh mà app không xin.
- Bài, album, ca sĩ, playlist không có ảnh bìa thì hiện logo app (`LogoCover`), cả ở thông báo và màn hình khóa; đang tải ảnh thì vẫn là ô xám (chủ dự án chốt 26/12/2026).
- iOS chỉ để xem thử: quét thư mục Documents của app, chép nhạc vào bằng app Files.
- Công tắc `This phone` ở màn Nguồn: chưa có server thì bật sẵn và hỏi quyền **một lần** lúc mở app đầu tiên. Người đã có server khi cập nhật thì tắt sẵn, không hỏi.
- Quét lại khi mở app và khi quay lại app, chỉ khi dấu của MediaStore đổi; hoặc khi người dùng bấm `Scan again`.
- Quét trọn vẹn mà không có bài nào thì xóa hết bài cũ khỏi thư viện. Thiếu quyền hay lỗi thì **không xóa gì**: phần hệ điều hành phải ném lỗi, không trả danh sách rỗng.
- Tắt công tắc: bỏ bài khỏi thư viện và hàng đợi, giữ playlist. Đang phát bài trong máy thì dừng ở bài kế còn lại; chỉ khi không còn bài nào hàng đợi mới rỗng. Gỡ server cũng vậy.
- Playlist nhạc trong máy lưu trên máy (`LocalPlaylistStore`), dùng chung bảng `playlists` và `playlist_tracks`. Không trộn bài trong máy với bài của server, và phải nói rõ khi người dùng thử.
- Không có nút tải, ghi nhận đã nghe hay chờ mạng cho nhạc trong máy.
- Lời: lời trong file (ID3, FLAC, M4A) trước, rồi file `.lrc` cùng tên cạnh bài; chỗ nào có lời theo giờ thì chỗ đó thắng. Quyền đọc nhạc đã gồm file `.lrc` (mã nguồn Android 11 trở lên coi nó là phụ đề), nên không hỏi thêm thư mục; riêng Android 10 không cho đọc nên công tắc bị khóa. **Không thêm `requestLegacyExternalStorage`**: bản cập nhật mới có cờ này thì Android thu hồi quyền đọc nhạc đã cho (gặp thật khi thử nâng cấp 26/12/2026). Đã đọc được trên Android 17; Android 12 chưa thử.
- Thư mục: `Track.path` là "phone/..." hoặc "<mã thẻ nhớ>/...", lấy từ cột `_data` của MediaStore. Cây thư mục dựng trong bộ nhớ bằng `MusicFolder`, không quét ổ đĩa. Nút thư mục chỉ hiện khi có nhạc trong máy.
- Bài `dsf`, `dff` mà hệ thống không biết ca sĩ và album thì đọc ID3 trong file. Hệ thống đã biết thì giữ nguyên, kể cả khi tag ghi sai; không đoán theo tên thư mục.
- Giới hạn đã biết: id là id của MediaStore. Máy dựng lại MediaStore (xóa dữ liệu của nó, đổi máy) thì id đổi, playlist trong máy mất bài.

## 6c. Tìm lời trên LRCLIB

- Theo https://lrclib.net/docs, xem ngày 26/12/2026. Tắt cho tới khi người dùng tự bật ở màn Lyrics.
- Chỉ hỏi khi người dùng mở lời của một bài mà nơi khác không có. Không bao giờ hỏi trước lúc tải bài hay quét nhạc.
- Chỉ gửi tên bài, ca sĩ, album, độ dài. `User-Agent` là tên chung, không có thông tin liên hệ.
- Kết quả lưu ở `track_lyrics` với nguồn `lrclib`; "không có lời" thì 7 ngày sau hỏi lại. Lỗi mạng không được nhớ.
- 429, 503: chờ theo `Retry-After`, cộng ngẫu nhiên tới 30%, nhớ cả khi đóng app. Hỏi lần lượt, cách nhau 300 ms.
- Tắt công tắc thì ngừng hỏi ngay và lời đã lấy cũng không hiện.

## 7. Dữ liệu trong máy

| Bảng | Trường chính |
|---|---|
| `accounts` | id, type, name, baseUrl, userName, lastSyncAt |
| `albums` | accountId, remoteId, title, albumArtist, year, coverId, addedAt |
| `tracks` | accountId, remoteId, albumId, title, artist, discNo, trackNo, durationMs, suffix, bitDepth, sampleRate, sizeBytes, coverId, genre, addedAt, trackGain, trackPeak, serverPlays, serverPlayedAt, path |
| `favourites` | accountId, trackId, addedAt |
| `play_stats` | accountId, trackId, số lượt nghe trên máy, lần nghe cuối |
| `playlists`, `playlist_tracks` | accountId, remoteId, name, readOnly; vị trí trong playlist |
| `downloads` | track, trạng thái, đường dẫn, số byte, lỗi |
| `track_lyrics` | track, nội dung (null là bài không có lời), lúc hỏi server |
| `playback_state` | Hàng đợi, bài hiện tại, vị trí, trộn, lặp |

- Bảng đang ở phiên bản 4. Đổi bảng thì tăng `schemaVersion`, viết bước nâng cấp chỉ thêm chứ không dựng lại, và thêm test như `test/core/database_migration_test.dart`.
- Không có bảng ca sĩ: danh sách ca sĩ gom từ album artist của `albums`.
- Mật khẩu và API key chỉ nằm trong secure storage, theo `accountId`.
- Trường server không trả (ví dụ `bitDepth`) để null và ẩn khỏi giao diện, không đoán.
- Đồng bộ ghi theo từng trang. Chỉ xóa bài không còn trên server **sau khi** đồng bộ xong trọn vẹn; bị ngắt giữa chừng thì không xóa gì.
- Xóa một server thì xóa thư viện, file tải và mật khẩu của server đó, có hỏi trước.

**Sắp xếp:** album theo album artist, rồi năm, rồi tên. Bài trong album theo số đĩa, rồi số bài, rồi tên. Thiếu số đĩa thì coi là đĩa 1. Bỏ `The`, `A`, `An` ở đầu khi sắp tên ca sĩ.

## 8. Phát nhạc

- Bài đã tải thì phát file trong máy, kể cả khi có mạng.
- Chuẩn bị trước bài kế để nối liền, không có khoảng lặng.
- Mất mạng: phát hết phần đã đệm, rồi chuyển sang trạng thái chờ. Giữ vị trí, thử lại với khoảng cách tăng dần, tự phát tiếp khi có mạng. **Không tự nhảy bài.**
- File lỗi hoặc server báo không có bài: báo ngắn rồi sang bài kế. Dừng sau 3 bài lỗi liên tiếp.
- Bài DSD (`dsf`, `dff`) nằm trong máy: tự giải mã, xem "DSD" bên dưới. Loại không đọc được (DFF nén DST, hơn 2 kênh, hơn DSD256) thì giữ trong danh sách, báo một lần rồi nhảy tới bài phát được, không tính là bài lỗi. DSD trên server thì nhờ server đổi dạng ngay từ đầu, vì file gốc quá nặng để phát qua mạng.
- Rút tai nghe hoặc mất Bluetooth: tạm dừng. Cắm lại: **không tự phát**.
- Cuộc gọi đến: tạm dừng, chỉ phát tiếp nếu trước đó đang phát.
- Mở lại app: khôi phục hàng đợi và vị trí, ở trạng thái tạm dừng.
- Hàng đợi: bài người dùng tự thêm phát trước, rồi mới tới phần còn lại của album hoặc playlist.
- Trộn: tắt trộn thì trở về thứ tự gốc, bài đang phát không bị ngắt.
- Giới hạn trên iOS: bài FLAC phát thẳng từ server có thể tua sai chỗ hoặc hết bài sớm, vì iOS đoán vị trí theo bitrate trung bình. Bài đã tải thì tua đúng. Khi iOS bỏ dở ngay sau chỗ tua, app phát lại bài đó từ đầu, không nhảy sang bài kế. Chỗ tua lệch thì không sửa vì chỉ phát hành Android; Android dùng ExoPlayer, chưa thử tua FLAC trên máy thật.
- Hẹn giờ tắt: 15, 30, 45, 60 phút hoặc hết bài.
- Tốc độ: 0.5 đến 2.0, bước 0.1, giữ nguyên cao độ.

**Bộ chỉnh âm**

- Tự làm, 10 dải cách nhau một quãng tám, từ -15 đến +15 dB: `ParametricEqualizer` trong `packages/just_audio`. Tiếng 16-bit đi qua `EqualizerProcessor`, tiếng 24-bit và DSD đi qua `FloatTrack`; một bài chỉ đi một trong hai đường. **Không dùng `AndroidEqualizer` cùng lúc.**
- Tắt thì từng mẫu tiếng giữ nguyên, không bị đụng vào.
- Đường tự chỉnh lưu theo tần số, nên cài đặt năm dải của bản cũ tự chuyển sang mười dải.
- `Prevent clipping` (bật sẵn) hạ cả bài đúng bằng chỗ được nâng nhiều nhất khi các dải cộng lại. Vì vậy số dB hạ có thể lớn hơn dải cao nhất.
- Cấu hình tai nghe: đọc `ParametricEQ.txt` của AutoEq (PK, LS, HS). Có dòng không hiểu thì từ chối cả file. Chạy trước đường tự chỉnh. Giữ lâu một dòng để xóa.
- **Không dùng hiệu ứng nào của Android** (`LoudnessEnhancer`, `Equalizer`...). R4 phát nhiều bài qua đường tiếng trực tiếp; gắn hiệu ứng vào đó thì nhạc im hoặc app tự đóng. Máy ảo không có đường này nên không lộ lỗi. Phần Java của just_audio đã bỏ hết các lớp đó.
- Tăng âm lượng: `Limiter.java`, chạy sau các bộ lọc, chung cho tiếng 16-bit, 24-bit và DSD. Dưới 70% mức tối đa thì tăng đủ số dB; phía trên thì nén dần, không bao giờ quá mức tối đa. Hai kênh hạ cùng nhau. Mức 0 thì từng mẫu tiếng giữ nguyên.
- Tăng âm lượng tối đa 10 dB.
- Làm đều âm lượng dùng `replayGain` của server và chỉ hạ xuống, để không vỡ tiếng. Bài không có số liệu giữ nguyên. Không bài nào có số liệu thì ẩn công tắc. Nhạc trong máy không có số liệu này.
- Không có cài đặt riêng cho từng thiết bị nghe: `audio_session` chỉ liệt kê thiết bị đang nối, không cho biết tiếng đang ra thiết bị nào.

**Tiếng ra 24-bit** (`High-resolution output`, mặc định tắt)

- Tắt: tiếng ra 16-bit như just_audio gốc. Bật: gửi đủ 24-bit, đúng tần số của file, nếu máy có đường ra trực tiếp nhận số nguyên 32-bit (Android 12 trở lên); không có thì gửi số thực qua bộ trộn của máy.
- Khi bật thì bộ chỉnh âm và tăng âm lượng vẫn chạy. Bỏ khoảng lặng và tốc độ phát không dùng được: khóa các nút và nói bằng một câu, giữ nguyên cài đặt cũ.
- Kiểu tiếng ra chỉ đặt được lúc tạo bộ phát. Đổi công tắc thì `JustAudioEngine` thay bộ phát rồi mở lại đúng bài, đúng chỗ.
- Android chỉ dùng đường ra trực tiếp cho tần số cao hơn tần số bộ trộn (R4: 44,1 kHz). Vì vậy bài 44,1 kHz 24-bit vẫn ra 16-bit dù bật.
- Đo trên HiBy R4 bằng `dumpsys media.audio_flinger`, 26/12/2026:

| File | Tắt | Bật |
|---|---|---|
| 44,1 kHz, 16 và 24-bit | 44,1 kHz, 16-bit, qua bộ trộn | Như khi tắt |
| 48, 88,2, 96 kHz, 24-bit | Đúng tần số, 16-bit | Đúng tần số, 24-bit |
| DSD64 | 176,4 kHz, 16-bit | 176,4 kHz, 24-bit |

- Máy từ chối định dạng thì tự về tiếng thường, phát tiếp, tắt công tắc và báo một câu. Không bao giờ để im tiếng.

**DSD**

- `DsdExtractor` đọc DSF và DFF không nén, mono hoặc stereo, DSD64 đến DSD256. `DsdDecimator` lọc hai bước và hạ xuống PCM 24-bit ở 176,4 hoặc 192 kHz.
- Mức tối đa của DSD bằng mức tối đa của PCM để không vỡ tiếng, nên bài DSD nghe nhỏ hơn CD thu lớn chừng 6 dB.
- Trên HiBy R4, bản release: DSD64 tốn khoảng 30 đến 40% một nhân, DSD128 khoảng 50 đến 65%, DSD256 khoảng 100%, giải mã nhanh hơn tiếng phát 1,6 lần nên chưa khựng. Bản debug và profile chậm hơn nhiều; muốn đo thì dùng bản release.
- Test bằng âm tự tạo: `./gradlew :just_audio:testDebugUnitTest` trong `android/`.
- Danh sách bài lấy từ MediaStore. Android gốc không coi `dsf`, `dff` là nhạc nên có thể không liệt kê; HiBy R4 thì có.

**Thông báo, màn hình khóa và widget**

- Thông báo có năm nút: yêu thích, bài trước, phát, bài sau, trộn. Từ Android 13 hệ thống tự xếp chỗ và tô màu, nên khác bản vẽ `LockScreen`: tim và trộn nằm bên phải thanh tua. Bản thu gọn có ba nút giữa.
- Nút trên widget chạy được khi app đã tắt: `WidgetButtonReceiver` mở phần Dart không có màn hình. Vì vậy `main()` không được chờ lệnh nào cần màn hình.
- Widget vẽ lại khi đổi bài hay đổi trạng thái; thanh tiến trình nhích mỗi 10 giây.
- Album ở widget Play again là 4 album đầu của kệ gáy đĩa.
- Màu widget nằm ở `res/values/widget_colors.xml` và `values-night`, theo theme của máy chứ không theo cài đặt trong app.

**Chi tiết bài:** `File` đọc từ phần đầu file. `Output` lấy từ luồng tiếng đang mở, chỉ cho bài đang phát; tiếng đi qua bộ trộn của máy thì chỉ ghi tần số, vì không biết số bit cuối.

**Lượt nghe:** một bài được đếm khi nghe quá nửa. Lượt đếm trên máy cộng với lượt của server; lượt đã gửi lên server thì không cộng thêm ở máy.

Android cần quyền `WAKE_LOCK`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK` và khai báo service theo [audio_service](https://pub.dev/packages/audio_service).

## 9. Nghe offline

- Tải một bài, một album hoặc một playlist. Không giới hạn số bài.
- Mặc định chỉ tải qua Wi-Fi. Mất Wi-Fi giữa chừng thì dừng, có lại thì tiếp tục.
- Tải vào file tạm. Kiểm tra số byte với kích thước server báo, đúng mới đổi sang tên chính thức. Sai thì tải lại một lần, vẫn sai thì hiện `Try again`.
- Khi mở app, đối chiếu bảng `downloads` với file thật. File biến mất thì báo, không im lặng bỏ qua.
- Lưu trong thư mục riêng của app. Hết dung lượng thì dừng và nói rõ.

## 10. Màn hình

| Bản vẽ | Đợt | Nội dung | Khác với bản vẽ ở đợt 1 |
|---|---|---|---|
| `Server` | 1 | Địa chỉ, tên, mật khẩu, trạng thái tìm thấy server | Mở từ màn Nguồn, Thư viện hoặc Downloads. Luôn đóng lại được, không bao giờ là màn đầu tiên |
| `Library` | 1 | Kệ gáy đĩa, album mới, chip Albums, Artists, Playlists, Songs | Ẩn chỗ quảng cáo trong bản vẽ. Nút thư mục là nút tròn cuối hàng chip |
| `LocalFirst`, `LocalEmpty`, `LocalLibrary` | 1 | Xin quyền đọc nhạc, máy chưa có bài, thư viện chỉ có nhạc trong máy | Bản vẽ ở canvas, chưa có trong `docs/blueprint/` |
| `FolderBrowse`, `FolderInside` | 1 | Thư mục theo điện thoại và thẻ nhớ, phát, trộn, tìm trong thư mục | Chỉ có một nơi chứa nhạc thì không hiện tên nơi đó |
| `Album` | 1 | Bìa, tải, trộn, phát, danh sách theo đĩa | |
| `Player` | 1 | Bìa, tên bài kế một dòng nhỏ ngay dưới bìa (chạm để mở Hàng đợi), thanh tua kèm chất lượng, tim, điều khiển, hàng icon Lời, Hẹn giờ, Tốc độ, Chỉnh âm, Hàng đợi | Phát từ playlist hay tìm kiếm thì ghi `Playing from` |
| `Lyrics`, `LyricsPlain`, `LyricsNone` | 1 | Lời chạy theo nhạc, chạm một dòng để tua; cuộn tay thì ngừng chạy theo và hiện nút quay lại | Cùng khung thanh tua và nút với `Player`, không được lệch nhau |
| `LyricsSources` | 1 | Bật tắt lời trong file, file `.lrc`, LRCLIB | Dòng `.lrc` là công tắc, không có nút Choose |
| `Waiting` | 1 | Khung như `Player`, bìa nhỏ lại, thẻ báo chờ mạng có giờ phát tiếp và nút `Play offline` | |
| `Search` | 1 | Album, bài, ca sĩ; tìm trong máy nên chạy được offline | |
| `Playlists` | 1 | Bốn ô danh sách tự động, rồi playlist của người dùng | Ẩn khối Import và Export |
| `AutoPlaylists` | 1 | Favourites, Recently added (30 ngày), Most played (50 bài), Not played lately (hơn 6 tháng) | Bản vẽ ở canvas |
| `SoundPro` | 1 | Công tắc, kiểu có sẵn, mười dải, cấu hình tai nghe, chống vỡ tiếng, tiếng ra 24-bit, tăng âm lượng, làm đều âm lượng, bỏ khoảng lặng | Ba dòng cuối không có trong bản vẽ, giữ lại từ bản trước. Không có dòng cài riêng từng thiết bị |
| `HeadphoneProfiles` | 1 | Chọn, nhập và xóa cấu hình tai nghe | |
| `SongMenu` | 1 | Menu của mọi dòng bài hát và màn Đang phát, kèm chi tiết bài | Bản vẽ ở canvas |
| `Playlist` | 1 | Bài trong playlist, thêm bài | Playlist chỉ đọc thì ẩn nút thêm |
| `SelectSongs` | 1 | Chọn nhiều bài để thêm, phát kế tiếp hoặc tải | |
| `Queue` | 1 | Đang phát, bài tự thêm, phần còn lại; kéo để đổi thứ tự; thanh tua và nút cố định phía dưới | `Clear` chỉ bỏ bài tự thêm |
| `Downloads` | 1 | Dung lượng, công tắc Wi-Fi, trạng thái từng album | |
| `Sources` | 1 | Dòng This phone có công tắc, danh sách server, đồng bộ lại | Chỉ có nhạc trong máy, Navidrome, Subsonic. Không có khối tắt quảng cáo |
| `Settings` | 1 | Theme, âm thanh, phát và tải, ngôn ngữ | Không có dòng quảng cáo. Ẩn dòng Language khi mới có một ngôn ngữ |
| `Main`, `Folders`, `Scanning` | 2 trở đi | Chọn nguồn, chọn thư mục | Chưa dựng |

Màn nào cũng phải có trạng thái trống, đang tải và lỗi. Không có mạng thì thư viện vẫn mở được; bài chưa tải hiện mờ.

**Kệ gáy đĩa** là nét riêng của app: 8 album nghe gần nhất, màu gáy lấy từ ảnh bìa, tên chạy dọc. Độ tương phản chữ trên gáy tối thiểu 4.5:1.

## 11. Theme

Hai theme Light và Dark, chọn trong Cài đặt: Light, Dark, System. Mặc định System.

Tinh thần: ảnh bìa và chữ lớn, nút phát tròn như app nhạc phổ biến; bề mặt phẳng nhiều lớp, viền mảnh như Fluent. **Không dùng logo, màu nhận diện, icon hay font riêng của Spotify, Microsoft hoặc bất kỳ nguồn nhạc nào.**

| Token | Light | Dark |
|---|---|---|
| `background` | `#F4F5F5` | `#121413` |
| `surface` | `#FFFFFF` | `#1E2120` |
| `surfaceMuted` | `#E6E9E8` | `#2C302E` |
| `outline` | `#DDE1DF` | `#303533` |
| `control` | `#737A76` | `#8A928E` |
| `text` | `#1A1C1B` | `#F5F7F6` |
| `textMuted` | `#565C59` | `#ABB3AF` |
| `accent` | `#C4380C` | `#FF8B5E` |
| `onAccent` | `#FFFFFF` | `#2A0D02` |
| `success` | `#1B6B4F` | `#6FD3A8` |
| `error` | `#A82C08` | `#FF9C7A` |

- Màu lấy từ `ThemeExtension`, không viết cứng trong widget.
- Font Figtree (giấy phép OFL), đóng gói trong app kèm file giấy phép.
- Bo góc: thẻ và ảnh bìa lớn 8, ô nhập 6, nút chính bo tròn hết.
- Nền màn Album và Đang phát chuyển từ màu ảnh bìa về `background`. Màu lấy được phải chỉnh để chữ vẫn đạt 4.5:1.
- Vùng chạm tối thiểu 48x48. Nút chỉ có icon phải có nhãn cho trình đọc màn hình. Giao diện không vỡ khi cỡ chữ hệ thống 1.3 lần.

## 12. Kiếm tiền

No ads. How to earn money is undecided. Quy ước quảng cáo chung của thư mục `games` không áp dụng cho app này; không thêm SDK quảng cáo hay mua hàng khi chưa hỏi.

## 13. Các mốc

**Mốc 0. Thử rủi ro.** Làm trên app thật, vì chủ dự án yêu cầu dựng luôn cả app ngày 23/12/2026.
- Phát FLAC 24-bit từ Navidrome, tắt màn hình 1 giờ trên 2 máy Android thật, không ngắt.
- Ngắt mạng 2 phút giữa bài rồi nối lại: phát tiếp đúng vị trí.
- Đồng bộ 10.000 bài: ghi lại thời gian và dung lượng.
- Phát ALAC bằng `format=raw`; không được thì thử bản chuyển mã.
- Ghi kết quả vào `docs/spike.md`. **Không đạt thì sửa trước khi làm đợt 2.**

**Mốc 1. Khung app.** Theme, điều hướng, cơ sở dữ liệu, connector Subsonic, màn `Server`, đồng bộ.
Đạt khi: kết nối được server thật, số bài trong máy khớp số bài trên server, ngắt giữa chừng không mất dữ liệu.

**Mốc 2. Thư viện và phát nhạc.** `Library`, `Album`, `Player`, `Waiting`, phát nền, màn hình khóa.
Đạt khi: nghe 1 giờ tắt màn hình không ngắt; album nhiều đĩa đúng thứ tự.

**Mốc 3. Offline.** `Downloads`, tải, kiểm tra file.
Đạt khi: bật chế độ máy bay vẫn nghe đủ bài đã tải; file hỏng được phát hiện.

**Mốc 4. Tìm kiếm, playlist, hàng đợi.**
Đạt khi: tìm trong 10.000 bài dưới 200 ms trên máy thật; sửa playlist thấy đúng trên server.

**Mốc 5. Hoàn thiện.** Cài đặt, hẹn giờ, tốc độ, nhiều server, trợ năng.

**Mốc 6. Thử máy thật.** Dừng ở đây. Đưa lên store phải hỏi chủ dự án.

## 14. Kiểm thử

- `domain`: unit test cho sắp xếp, hàng đợi, trộn, luật chờ mạng, luật tải, luật xóa sau đồng bộ, lời bài hát.
- Connector Subsonic: test với JSON mẫu của cả Navidrome và Subsonic gốc, gồm trường thiếu và các mã lỗi 40, 41, 50, 70.
- Có test khẳng định log không chứa mật khẩu, `t`, `s` hay `apiKey`.
- `test/screens/tour_*` đi qua mọi màn ở hai theme và cỡ chữ 1.3; đặt `SCREENSHOT_DIR=<thư mục>` để lưu ảnh mà soát. Không dùng golden vì chữ vẽ trên Mac và Linux lệch nhau.
- Trang cửa hàng nằm ở `android/fastlane/metadata/android/en-US/`. Đổi giao diện thì dựng lại ảnh bằng `tool/store/make_listing.sh`; ảnh dùng thư viện tự đặt trong `tool/store/sample_library.dart`, không dùng nhạc hay bìa thật.
- Icon gốc là `tool/store/icon.svg` (chữ R có đĩa than, chủ dự án chọn 25/12/2026). Đổi thì sửa cả vector trong `android/app/src/main/res/drawable/` và `lib/shared/widgets/app_logo.dart`, rồi chạy `tool/store/make_icons.sh`.
- Thời gian, số ngẫu nhiên và trạng thái mạng được truyền từ ngoài vào.
- Phát nền, Bluetooth và cuộc gọi phải thử tay trên máy thật; ghi rõ máy nào đã thử.

## 15. Điểm còn mở

- [x] Mã ứng dụng Android: `com.renolation.music` (25/12/2026)
- [ ] Các mục của mốc 0 trên điện thoại Android thật
- [x] Khóa ký bản lên Play: dùng chung khóa upload với Sinh tồn mini (chủ dự án chốt 25/12/2026), khai báo ở `android/key.properties`, không commit. Đưa lên bằng fastlane chung, xem `fastlane/README.md` ở thư mục gốc
- [ ] Thử nhạc trong máy trên điện thoại Android thật: hộp hỏi quyền, quét, ảnh bìa, phát nền
- [x] Tải lên cửa hàng mô tả, icon và ảnh mới cùng bản 3 (25/12/2026)
- [ ] Đã thử trên HiBy R4 (Android 12, 26/12/2026): xin quyền, quét, FLAC và WAV, bộ chỉnh âm gắn đúng luồng tiếng, tắt màn hình 5 phút khi cắm USB. Chưa có: nghe bằng tai, MP3, chạy lâu khi không cắm sạc
- [ ] Bộ chỉnh âm trên điện thoại vivo thật: nghe khác biệt, tai nghe Bluetooth, đổi thiết bị giữa bài
- [ ] Cách kiếm tiền (mục 12)
- [x] Tên app trên store: Renolation Music (25/12/2026)
- [ ] Dời M3U sang đợt sau (mục 3)
- [ ] Trang chính sách quyền riêng tư, cần trước khi lên store

## 16. Ghi chú cho đợt sau

Đã kiểm tra trong tài liệu ngày 23/12/2026:

- **Dropbox:** chạm 50 người dùng thì có 2 tuần để được duyệt; tối đa 500 người khi chưa duyệt.
- **Google Drive:** đọc cả thư mục cần quyền Restricted, chỉ dành cho ba nhóm app, app nghe nhạc không khớp rõ nhóm nào. Chưa xác minh thì tối đa 100 người dùng mới. Không quảng bá trước khi được duyệt.
- **pCloud:** tài khoản US dùng `api.pcloud.com`, EU dùng `eapi.pcloud.com`.

Chưa rõ, phải thử thật: Plex có chặn phát từ xa qua app khác không, Emby có đòi Premiere không, Box với tài khoản cá nhân.
