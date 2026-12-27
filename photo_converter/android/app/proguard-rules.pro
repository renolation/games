# The ads library brings WorkManager, which opens its Room database by reflection.
# The rules of that Room version do not keep the constructor, so R8 removes it and
# the release build crashes when it starts.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
