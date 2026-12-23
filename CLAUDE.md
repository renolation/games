# CLAUDE.md — Quy ước chung cho các game

Áp dụng cho mọi project trong thư mục `games/`. Stack: **Flutter + Flame + Riverpod**, tổ chức theo **Clean Architecture**.

Mỗi game có `CLAUDE.md` riêng (luật chơi, số liệu, màn hình, mốc làm việc). File này quy định **cách viết code**; file của game quy định **viết cái gì**. Nếu mâu thuẫn về gameplay thì theo file của game, còn về kiến trúc thì theo file này.

## 1. Quy tắc làm việc

- Đọc `CLAUDE.md` của game và thư mục `docs/blueprint/` trước khi viết code.
- Mỗi lần làm một mốc nhỏ. Xong thì chạy `dart format .`, `flutter analyze`, `flutter test`, rồi báo kết quả.
- Không đoán API. Kiểm tra mã nguồn gói trong pub cache hoặc tài liệu chính thức.
- Không thêm thư viện ngoài danh sách ở mục 2 khi chưa hỏi.
- Không commit keystore, khóa bí mật, ID quảng cáo thật.
- Tên biến, file, class viết bằng tiếng Anh. Chữ hiển thị cho người chơi bằng tiếng Việt, gom về một chỗ.

## 2. Tech stack

| Mục | Gói | Ghi chú |
|---|---|---|
| SDK | Flutter >= 3.41, Dart >= 3.11 | |
| Engine | `flame: ^1.38.2` | Không dùng bản 2.0.0-dev |
| State, DI | `flutter_riverpod: ^3.5.0` | |
| Cầu nối Flame | `flame_riverpod: ^5.5.5` | |
| Âm thanh | `flame_audio` | |
| Lưu trữ | `shared_preferences` | |
| Quảng cáo | `google_mobile_ads: ^9.3.0` | Chỉ khi game có quảng cáo |
| Test | `flutter_test`, `flame_test`, `mocktail` | dev_dependencies |

Sau `flutter pub get`, nếu các phiên bản xung đột thì báo lại, không tự hạ phiên bản hay dùng `dependency_overrides`. Commit `pubspec.lock`.

## 3. Clean Architecture

Chia theo tính năng, mỗi tính năng có các tầng riêng.

```
lib/
  main.dart                 # ProviderScope, khởi tạo plugin
  app/                      # MaterialApp, router, theme
  core/                     # dùng chung: error, constants, utils, extensions
  features/
    <feature>/
      domain/
        entities/           # object nghiệp vụ, bất biến
        repositories/       # abstract interface
        usecases/           # một việc một class
      data/
        models/             # DTO, fromJson/toJson
        datasources/        # shared_preferences, plugin, API
        repositories/       # implement interface của domain
      presentation/
        providers/          # Riverpod Notifier
        screens/
        widgets/
        game/               # chỉ ở feature gameplay: FlameGame, components, systems
test/                       # cùng cấu trúc với lib/
```

Feature thường gặp: `gameplay`, `progression` (xu, nâng cấp, kỷ lục), `ads`, `settings`.

### Chiều phụ thuộc

```
presentation  →  domain  ←  data
```

- `domain` là Dart thuần: **không** import Flutter, Flame, Riverpod hay plugin.
- `data` cài đặt interface của `domain`. Lỗi từ plugin được bắt ở đây và đổi thành kiểu lỗi của app.
- `presentation` chỉ gọi usecase hoặc interface của `domain`, không import `data`.
- Feature không import `data` hay `presentation` của feature khác. Cần dùng chung thì qua `domain` hoặc đưa vào `core`.
- Nơi duy nhất nối interface với bản cài đặt là file provider DI (`features/<feature>/<feature>_di.dart`).
- Không tạo usecase chỉ để chuyển tiếp một lời gọi không có luật gì; khi đó provider gọi thẳng repository interface.

## 4. Riverpod

- Dùng `Notifier`, `AsyncNotifier`, `Provider`. Không dùng `StateProvider`, `StateNotifier`, `ChangeNotifierProvider` (API cũ).
- Viết provider thủ công, chưa dùng code generation.
- State bất biến, có `copyWith`, so sánh được bằng giá trị.
- Trong `build` dùng `ref.watch`; trong callback dùng `ref.read`; side effect (điều hướng, snackbar) dùng `ref.listen`.
- Dùng `select` khi widget chỉ cần một phần state.
- Mặc định `autoDispose` cho state theo màn hình hoặc theo ván; giữ sống cho cài đặt, tiến trình, service.
- Không truyền `WidgetRef` vào `domain` hay `data`.

```dart
final coinsProvider = NotifierProvider<CoinsNotifier, int>(CoinsNotifier.new);

class CoinsNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void add(int amount) => state = state + amount;
}
```

## 5. Flame

- `FlameGame` và component thuộc tầng `presentation`. Luật chơi (sát thương, XP, điểm) nằm ở `domain`, component chỉ gọi tới.
- Kết nối Riverpod bằng `RiverpodAwareGameWidget`, `RiverpodGameMixin` (trên game), `RiverpodComponentMixin` (trên component cần đọc provider).
- **State theo frame** (vị trí, vận tốc, đạn, địch) để trong component. **Không** đẩy vào Riverpod.
- **State theo sự kiện** (máu, XP, điểm, giây còn lại, trạng thái ván) đẩy vào provider, chỉ khi giá trị thay đổi.
- HUD và menu trong ván dùng `overlays`, viết bằng widget Flutter.
- Vòng đời component: tải tài nguyên ở `onLoad`, không tải trong `update` hay `render`.
- Chuyển động nhân với `dt`, không phụ thuộc số khung hình.
- Object pool cho vật sinh ra liên tục; tái dùng `Paint`, `Vector2` trong vòng lặp.
- Dùng `CameraComponent` và `World`; kích thước logic cố định để các máy hiển thị như nhau.

## 6. Kiểm thử

- `domain`: unit test cho mọi luật và usecase, gồm cả trường hợp biên.
- `data`: test repository với datasource giả (`mocktail`).
- Provider: test bằng `ProviderContainer.test()`, thay phụ thuộc bằng `overrides`.
- Game: test component bằng `flame_test`.
- Thời gian và số ngẫu nhiên được truyền từ ngoài vào để test lặp lại được.

## 7. Code style

- `analysis_options.yaml` dùng `flutter_lints`, bật `strict-casts`, `strict-raw-types`.
- File `snake_case`, class `PascalCase`; một class công khai chính mỗi file.
- Ưu tiên `const`; hạn chế `!`; không dùng `dynamic` ngoài lớp parse dữ liệu.
- Số gameplay gom vào một file cấu hình, không viết cứng rải rác.
- Comment giải thích **lý do**, không kể lại code.

## 8. Định nghĩa "xong"

Chạy được trên máy hoặc giả lập; analyze sạch; test qua; đúng chiều phụ thuộc ở mục 3; nói rõ phần nào chưa kiểm được.
