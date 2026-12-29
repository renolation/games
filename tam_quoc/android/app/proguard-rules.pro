# AdMob kéo theo WorkManager, và WorkManager mở cơ sở dữ liệu Room bằng
# reflection. R8 bỏ mất hàm khởi tạo này nên bản release văng ngay khi mở.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
