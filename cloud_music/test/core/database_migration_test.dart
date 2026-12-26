import 'package:cloud_music/core/database/app_database.dart';
import 'package:cloud_music/features/library/data/drift_library_repository.dart';
import 'package:cloud_music/features/library/domain/entities/media_key.dart';
import 'package:cloud_music/features/playlists/data/drift_auto_playlist_repository.dart';
import 'package:cloud_music/features/playlists/data/drift_playlist_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

/// Cấu trúc của bản 1.0.0 (3), chép nguyên từ sqlite_master.
const _version2 = """
CREATE TABLE "accounts" ("id" TEXT NOT NULL, "name" TEXT NOT NULL, "base_url" TEXT NOT NULL, "user_name" TEXT NOT NULL, "product" TEXT NOT NULL, "last_sync_at" INTEGER NULL, PRIMARY KEY ("id"));
CREATE TABLE "albums" ("account_id" TEXT NOT NULL, "remote_id" TEXT NOT NULL, "title" TEXT NOT NULL, "title_sort" TEXT NOT NULL, "artist" TEXT NOT NULL, "artist_sort" TEXT NOT NULL, "search_text" TEXT NOT NULL, "year" INTEGER NULL, "cover_id" TEXT NULL, "added_at" INTEGER NULL, "last_played_at" INTEGER NULL, "sync_run" INTEGER NOT NULL, PRIMARY KEY ("account_id", "remote_id"));
CREATE TABLE "tracks" ("account_id" TEXT NOT NULL, "remote_id" TEXT NOT NULL, "album_id" TEXT NULL, "title" TEXT NOT NULL, "title_sort" TEXT NOT NULL, "artist" TEXT NOT NULL, "album_title" TEXT NOT NULL, "search_text" TEXT NOT NULL, "disc_no" INTEGER NULL, "track_no" INTEGER NULL, "duration_ms" INTEGER NOT NULL, "suffix" TEXT NULL, "bit_depth" INTEGER NULL, "sample_rate" INTEGER NULL, "bit_rate" INTEGER NULL, "size_bytes" INTEGER NULL, "cover_id" TEXT NULL, "sync_run" INTEGER NOT NULL, PRIMARY KEY ("account_id", "remote_id"));
CREATE TABLE "playlists" ("account_id" TEXT NOT NULL, "remote_id" TEXT NOT NULL, "name" TEXT NOT NULL, "read_only" INTEGER NOT NULL CHECK ("read_only" IN (0, 1)), "song_count" INTEGER NOT NULL, "duration_ms" INTEGER NOT NULL, PRIMARY KEY ("account_id", "remote_id"));
CREATE TABLE "playlist_tracks" ("account_id" TEXT NOT NULL, "playlist_id" TEXT NOT NULL, "position" INTEGER NOT NULL, "track_id" TEXT NOT NULL, PRIMARY KEY ("account_id", "playlist_id", "position"));
CREATE TABLE "downloads" ("account_id" TEXT NOT NULL, "track_id" TEXT NOT NULL, "status" TEXT NOT NULL, "file_name" TEXT NULL, "size_bytes" INTEGER NOT NULL DEFAULT 0, "added_at" INTEGER NOT NULL, PRIMARY KEY ("account_id", "track_id"));
CREATE TABLE "track_lyrics" ("account_id" TEXT NOT NULL, "track_id" TEXT NOT NULL, "content" TEXT NULL, "checked_at" INTEGER NOT NULL, PRIMARY KEY ("account_id", "track_id"));
CREATE TABLE "playback_states" ("id" INTEGER NOT NULL DEFAULT 0, "queue_json" TEXT NOT NULL, PRIMARY KEY ("id"));
CREATE INDEX albums_sort ON albums (artist_sort, year, title_sort);
CREATE INDEX tracks_album ON tracks (account_id, album_id);
CREATE INDEX tracks_title ON tracks (title_sort);
""";

void main() {
  test('nâng từ bản 1.0.0 (3) giữ nguyên dữ liệu cũ', () async {
    final db = AppDatabase(
      NativeDatabase.memory(
        setup: (raw) => raw
          ..execute(_version2)
          ..execute("""
INSERT INTO accounts VALUES ('a', 'Home', 'https://x', 'mira', 'navidrome', 5);
INSERT INTO albums VALUES
  ('a', 'al1', 'Harbour Lights', 'harbour lights', 'Mira Solen', 'mira solen',
   'harbour lights mira solen', 2019, 'c1', 1700000000, 1710000000, 1);
INSERT INTO tracks VALUES
  ('a', 't1', 'al1', 'Lanterns', 'lanterns', 'Mira Solen', 'Harbour Lights',
   'lanterns', 1, 1, 200000, 'flac', 24, 96000, NULL, 1000, 'c1', 1);
INSERT INTO playlists VALUES ('a', 'p1', 'Kitchen', 0, 1, 200000);
INSERT INTO playlist_tracks VALUES ('a', 'p1', 0, 't1');
INSERT INTO downloads VALUES ('a', 't1', 'done', 't1.flac', 1000, 1700000000);
PRAGMA user_version = 2;
"""),
      ),
    );
    addTearDown(db.close);
    final library = DriftLibraryRepository(db);
    final playlists = DriftPlaylistRepository(db: db, sourceOf: (_) => null);
    final lists = DriftAutoPlaylistRepository(db);

    final song = (await library.watchSongs().first).single;
    expect((song.title, song.bitDepth, song.genre), ('Lanterns', 24, null));
    expect((await library.watchAlbums().first).single.addedAt, isNotNull);
    expect((await playlists.watchAll().first).single.name, 'Kitchen');
    expect(
      await playlists.watchEntries(const MediaKey('a', 'p1')).first,
      hasLength(1),
    );
    expect(await db.select(db.downloads).get(), hasLength(1));
    expect(await db.select(db.accounts).get(), hasLength(1));

    // Cột và bảng mới dùng được ngay trên dữ liệu cũ.
    await lists.recordPlay(song.key, DateTime(2026), isOnServer: false);
    expect((await lists.playsOf(song.key)).plays, 1);
    await library.writePage(
      'a',
      2,
      albums: const [],
      tracks: [track('t1', genre: 'Folk', gain: -7)],
    );
    expect((await library.watchSongs().first).single.genre, 'Folk');
  });
}
