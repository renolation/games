import '../../../core/database/app_database.dart';
import '../domain/entities/album.dart';
import '../domain/entities/media_key.dart';
import '../domain/entities/track.dart';

extension TrackRowMapper on TrackRow {
  Track toTrack() => Track(
    key: MediaKey(accountId, remoteId),
    title: title,
    artist: artist,
    albumTitle: albumTitle,
    albumId: albumId,
    discNo: discNo,
    trackNo: trackNo,
    duration: Duration(milliseconds: durationMs),
    suffix: suffix,
    bitDepth: bitDepth,
    sampleRate: sampleRate,
    bitRate: bitRate,
    sizeBytes: sizeBytes,
    coverId: coverId,
    genre: genre,
    addedAt: addedAt,
    gain: trackGain,
    peak: trackPeak,
    serverPlays: serverPlays,
    serverPlayedAt: serverPlayedAt,
    path: path,
  );
}

extension AlbumRowMapper on AlbumRow {
  Album toAlbum() => Album(
    key: MediaKey(accountId, remoteId),
    title: title,
    artist: artist,
    year: year,
    coverId: coverId,
    addedAt: addedAt,
  );
}
