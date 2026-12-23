# Sinh tồn mini

Game sinh tồn 2D màn dọc. Luật chơi, màn hình và các mốc: [CLAUDE.md](CLAUDE.md).

Cần Dart >= 3.14 (đang dùng Flutter 3.50.1), vì `flutter_riverpod` 3.5 không chạy được trên Flutter 3.41.

```bash
flutter pub get
flutter run
```

Âm thanh trong `assets/audio/` được tạo bằng `python3 tool/generate_audio.py`; sửa script rồi chạy lại để đổi tiếng.

Bản debug có ba nút `[Lên cấp]`, `[Gục ngã]`, `[Thắng]` trên màn chơi để thử nhanh; bản release không có.
