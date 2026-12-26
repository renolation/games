abstract final class AppRoutes {
  // Navigator gốc, che cả thanh điều hướng.
  static const shell = '/';
  static const connect = '/connect';
  static const player = '/player';
  static const queue = '/queue';
  static const lyrics = '/lyrics';
  static const selectSongs = '/select-songs';
  static const settings = '/settings';
  static const sound = '/sound';
  static const headphoneProfiles = '/headphone-profiles';
  static const lyricsSources = '/lyrics-sources';
  static const privacy = '/privacy';

  // Navigator trong từng tab, giữ thanh phát nhỏ.
  static const tabRoot = 'tab';
  static const album = 'album';
  static const artist = 'artist';
  static const playlist = 'playlist';
  static const autoPlaylist = 'auto-playlist';
  static const folder = 'folder';
}
