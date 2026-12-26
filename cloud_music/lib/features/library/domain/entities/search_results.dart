import 'album.dart';
import 'artist.dart';
import 'track.dart';

class SearchResults {
  const SearchResults({
    this.albums = const [],
    this.tracks = const [],
    this.artists = const [],
  });

  final List<Album> albums;
  final List<Track> tracks;
  final List<Artist> artists;

  bool get isEmpty => albums.isEmpty && tracks.isEmpty && artists.isEmpty;
}
