/// Mọi chữ hiển thị của app. Chỉ có tiếng Anh ở đợt 1.
abstract final class AppStrings {
  static const appName = 'Renolation Music';

  // Chung
  static const cancel = 'Cancel';
  static const save = 'Save';
  static const delete = 'Delete';
  static const remove = 'Remove';
  static const clear = 'Clear';
  static const tryAgain = 'Try again';
  static const back = 'Back';
  static const close = 'Close';
  static const more = 'More options';
  static const play = 'Play';
  static const pause = 'Pause';
  static const next = 'Next song';
  static const previous = 'Previous song';
  static const shuffle = 'Shuffle';
  static const loading = 'Loading';
  static const somethingWrong = 'Something went wrong. Please try again.';

  // Điều hướng
  static const library = 'Library';
  static const search = 'Search';
  static const downloads = 'Downloads';
  static const sources = 'Sources';

  // Kết nối server
  static const connectTitle = 'Connect to Navidrome or Subsonic';
  static const connectBody =
      'Use the same address and sign-in as on your computer.';
  static const serverAddress = 'Server address';
  static const serverAddressHint = 'https://music.example.com';
  static const userName = 'User name';
  static const password = 'Password';
  static const apiKey = 'API key';
  static const useApiKey = 'Use an API key instead';
  static const usePassword = 'Use a password instead';
  static const showPassword = 'Show password';
  static const hidePassword = 'Hide password';
  static const signInStored = 'Your sign-in is stored only on this phone.';
  static const connect = 'Connect';
  static const connecting = 'Connecting';
  static const fieldRequired = 'Required';
  static const insecureTitle = 'This connection is not encrypted';
  static const insecureBody =
      'The address starts with http://. Anyone on the same network could see '
      'what you play and copy your sign-in. Only continue on a network you '
      'trust.';
  static const continueAnyway = 'Continue anyway';

  // Lỗi kết nối
  static const errorUnreachable =
      "Can't reach this server. Check the address and your connection.";
  static const errorCredentials = 'Wrong user name or password.';
  static const errorApiKey = "This API key doesn't work.";
  static const errorToken =
      "This server doesn't accept this kind of sign-in. Try an API key.";
  static const errorVersion = "This server version isn't supported.";
  static const errorNotAllowed = "Your account can't do this on the server.";
  static const errorCertificate =
      "This server's security certificate isn't trusted.";
  static const errorAddress = "This address isn't valid.";
  static const errorNotSubsonic =
      'No Navidrome or Subsonic server was found at this address.';
  static const errorNotFound = "This isn't on the server any more.";
  static const errorServer = 'The server reported a problem. Try again later.';
  static const errorAlreadyAdded = 'This account is already connected.';
  static const errorPhoneAccess =
      'The app needs your permission to see the music on this phone.';
  static const errorPhoneScan =
      "Couldn't read the music on this phone. Please scan again.";

  // Thư viện
  static const albums = 'Albums';
  static const artists = 'Artists';
  static const playlists = 'Playlists';
  static const songs = 'Songs';
  static const recentlyAdded = 'Recently added';
  static const allAlbums = 'All albums';
  static const shuffleAll = 'Shuffle all songs';
  static const unknownArtist = 'Unknown artist';
  static const emptyLibraryTitle = 'No music yet';
  static const emptyLibraryBody =
      'Your server has no songs, or it has not finished scanning them.';
  static const syncNow = 'Update library';
  static const download = 'Download';
  static const downloaded = 'Downloaded';
  static const removeDownload = 'Remove download';
  static const offlineTrack = "You're offline and this song isn't downloaded.";

  // Nhạc trong máy
  static const thisPhone = 'This phone';
  static const showPhoneMusic = 'Show music from this phone';
  static const localFirstTitle = 'Play the music on this phone';
  static const localFirstBody =
      'Allow access and your songs show up here. No sign-in needed.';
  static const localOffBody =
      'Turn this on and your songs show up here. No sign-in needed.';
  static const allowAccess = 'Allow access';
  static const openSettings = 'Open settings';
  static const showMySongs = 'Show my songs';
  static const connectServer = 'Connect a music server';
  static const localPromise =
      'The app only reads your music. It never changes or deletes files.';
  static const localEmptyTitle = 'No music on this phone yet';
  static const localEmptyBody =
      'Copy songs to the Music folder and scan again, or play from your own '
      'server.';
  static const scanAgain = 'Scan again';
  static const notScanned = 'Not scanned yet';
  static const phoneOff = 'Off';
  static const phoneNeedsAccess = 'Needs access to your music. Tap to allow.';
  static const phoneNeedsSettings =
      'Access is off. Tap to turn it on in settings.';

  // Thư mục
  static const browseFolders = 'Browse folders';
  static const sdCard = 'SD card';
  static const folderPath = 'Folder path';
  static const searchFolder = 'Search in this folder';
  static const folderGone = 'There is no music in this folder any more.';

  // Tìm kiếm
  static const searchHint = 'Songs, albums, artists';
  static const searchOffline = 'Search works even when you are offline.';

  // Đang phát
  static const playingFromAlbum = 'Playing from album';
  static const playingFrom = 'Playing from';
  static const nothingPlaying = 'Nothing is playing';
  static const waitingTitle = 'Waiting for connection';
  static const playDownloaded = 'Play offline';
  static const noDownloads = 'You have no downloaded music yet.';
  static const sleepTimer = 'Sleep timer';
  static const sleepOff = 'Turn off timer';
  static const sleepEndOfSong = 'End of this song';
  static const speed = 'Playback speed';
  static const queue = 'Queue';
  static const repeatOff = 'Repeat is off';
  static const repeatAll = 'Repeat all';
  static const repeatOne = 'Repeat one song';
  static const ready = 'Ready';
  static const seekLabel = 'Position in song';
  static const tooManyErrors =
      'Playback stopped because several songs could not be played.';

  // Lời bài hát
  static const lyrics = 'Lyrics';
  static const noLyrics = 'No lyrics for this song';
  static const noLyricsBody =
      'Lyrics come from your server. Add them to the song file or as an .lrc '
      'file there.';
  static const noLyricsBodyLocal =
      'This file has no lyrics inside it, and there is no .lrc file next to '
      'it.';
  static const noLyricsBodyOnline = "LRCLIB doesn't have them either.";
  static const noLyricsPlacesOff =
      'Some of the places the app can look in are turned off.';
  static const whereToLook = 'Where to look for lyrics';
  static const lyricsOffline =
      "You're offline, and these lyrics aren't saved on this phone.";
  static const lyricsError = "Couldn't load the lyrics.";
  static const lyricsBusy = 'LRCLIB is busy. Try again in a few minutes.';
  static const onThisPhone = 'On this phone';
  static const lyricsEmbedded = 'Lyrics inside song files';
  static const lyricsEmbeddedBody = 'Used first when a song has them';
  static const lyricsSidecar = '.lrc files next to songs';
  static const lyricsSidecarBody = 'Same name as the song, in the same folder';
  static const lyricsSidecarBlocked = "Android 10 doesn't let apps read them";
  static const online = 'Online';
  static const lyricsOnline = 'Find missing lyrics on LRCLIB';
  static const lyricsOnlineOff = 'Off until you turn it on';
  static const lyricsOnlineOn = 'Asked when you open the lyrics of a song';
  static const lyricsOnlineNote =
      'When this is on, the app sends the title, artist, album and length of '
      'the song you open lyrics for to lrclib.net. The music file never leaves '
      'your phone.';
  static const yourServer = 'Your server';
  static const serverKinds = 'Navidrome and Subsonic';
  static const serverLyrics = 'Always asked for songs that come from it';
  static const lyricsFromServer = 'From your server';
  static const lyricsWithOnline = 'On this phone and LRCLIB';
  static const backToCurrentLine = 'Back to current line';

  // Hàng đợi
  static const playingNow = 'Playing now';
  static const youAdded = 'You added';
  static const upNext = 'Up next';
  static const saveQueue = 'Save queue as playlist';
  static const queueEmpty = 'Nothing is lined up after this song.';
  static const reorder = 'Drag to reorder';

  // Menu bài hát
  static const playNext = 'Play next';
  static const addToQueue = 'Add to queue';
  static const addToPlaylist = 'Add to playlist';
  static const goToAlbum = 'Go to album';
  static const goToArtist = 'Go to artist';
  static const playSimilar = 'Play more like this';
  static const noSimilar = 'No similar songs in your library yet.';
  static const noArtistPage = "This artist isn't in your library.";
  static const addFavourite = 'Add to favourites';
  static const removeFavourite = 'Remove from favourites';

  // Chi tiết bài hát
  static const songDetails = 'Song details';
  static const detailTitle = 'Title';
  static const detailArtist = 'Artist';
  static const detailAlbum = 'Album';
  static const detailNumber = 'Track';
  static const detailLength = 'Length';
  static const detailGenre = 'Genre';
  static const detailFile = 'File';
  static const detailOutput = 'Output';
  static const detailSize = 'Size';
  static const detailAdded = 'Added';
  static const detailPlays = 'Played';
  static const detailLastPlayed = 'Last played';
  static const detailSource = 'From';
  static const removeFromPlaylist = 'Remove from this playlist';
  static const addedToQueue = 'Added to queue.';
  static const willPlayNext = 'Will play next.';

  // Danh sách tự động
  static const madeFromLibrary = 'Made from your library';
  static const yourPlaylists = 'Your playlists';
  static const favourites = 'Favourites';
  static const mostPlayed = 'Most played';
  static const notPlayedLately = 'Not played lately';
  static const overSixMonths = 'Over 6 months ago';
  static const emptyFavourites =
      'No favourites yet. Tap the heart on a song to keep it here.';
  static const emptyRecentlyAdded =
      'Nothing was added to your library in the last 30 days.';
  static const emptyMostPlayed =
      'Nothing here yet. Songs show up after you listen to them.';
  static const emptyNotPlayedLately =
      "Nothing here yet. Songs you haven't played for 6 months show up here.";

  // Âm thanh
  static const sound = 'Sound';
  static const soundAndEqualizer = 'Sound and equalizer';
  static const equalizer = 'Equalizer';
  static const reset = 'Reset';
  static const presetCustom = 'Custom';
  static const presetFlat = 'Flat';
  static const presetBass = 'Bass';
  static const presetVocal = 'Vocal';
  static const presetAcoustic = 'Acoustic';
  static const presetRock = 'Rock';
  static const volumeBoost = 'Volume boost';
  static const evenOut = 'Even out volume';
  static const evenOutBody = 'Loud and quiet songs play at one level';
  static const skipSilence = 'Skip silence';
  static const skipSilenceBody = 'Cuts long pauses inside songs';
  static const highResolution = 'High-resolution output';
  static const highResolutionBody = '24-bit when the song and phone allow it';
  static const highResolutionShort = 'high-resolution output';
  static const highResolutionOn =
      'The equalizer and volume boost work with high-resolution output. Skip '
      'silence and speed are paused.';
  static const speedPaused =
      'Playback speed is paused while high-resolution output is on.';
  static const highResolutionRefused =
      "This phone can't play high-resolution output, so it was turned off.";
  static const noEqualizer = "The equalizer isn't available on this device.";
  static const soundOff = 'Off';
  static const preventClipping = 'Prevent clipping';
  static const preventClippingIdle =
      'Turns songs down only when sound is boosted';
  static const preventClippingOff = 'Loud songs may crackle';
  static const headphoneProfile = 'Headphone profile';
  static const headphoneProfileBody =
      'Corrects how your headphones sound. Your own equalizer is added on top.';
  static const noProfile = 'None';
  static const noProfileBody = 'Only your equalizer';
  static const importProfile = 'Import a profile';
  static const importProfileNote =
      'Use a ParametricEQ.txt file from the AutoEq project, or any file in the '
      'same format. The file is read on your phone.';
  static const profileUnreadable =
      "This isn't a ParametricEQ file the app can read.";
  static const noFilePicker = "Couldn't open a file on this phone.";
  static const removeProfile = 'Remove profile';
  static const removeProfileBody = 'You can import the file again at any time.';
  static const volumeEvened = 'volume evened out';
  static const silenceSkipped = 'silence skipped';

  // Playlist
  static const newPlaylist = 'New playlist';
  static const playlistName = 'Playlist name';
  static const rename = 'Rename';
  static const renamePlaylist = 'Rename playlist';
  static const deletePlaylist = 'Delete playlist';
  static const emptyPlaylists =
      'No playlists yet. Tap the plus button to make one.';
  static const emptyPlaylist = 'This playlist is empty.';
  static const addSongs = 'Add songs';
  static const selectAll = 'Select all';
  static const selectNone = 'Clear all';
  static const readOnly = 'Read only';
  static const chooseSource = 'Where should it be saved?';
  static const someSongsSkipped =
      'Songs from other servers were left out of this playlist.';
  static const localSongsSkipped =
      "Songs on this phone and songs from a server can't share a playlist. "
      'Some were left out.';
  static const phonePlaylistsOnly =
      'Songs on this phone can only go in playlists saved on this phone.';
  static const serverPlaylistsOnly =
      'Songs from a server can only go in playlists on that server.';
  static const phonePlaylistOff =
      'This phone is turned off in Sources. Turn it on to see these songs.';

  // Tải
  static const downloadsSubtitle = 'Works without internet. Free, no limit.';
  static const wifiOnly = 'Download on Wi-Fi only';
  static const wifiOnlyBody = 'Mobile data is never used';
  static const anyNetworkBody = 'Mobile data may be used';
  static const emptyDownloads =
      'Nothing downloaded yet. Open an album and tap Download.';
  static const emptyDownloadsLocal =
      'Music on this phone already plays offline. Connect a server to download '
      'its songs here.';
  static const waitingWifi = 'Waiting for Wi-Fi';
  static const waitingNetwork = 'Waiting for connection';
  static const diskFull = 'Your phone is out of space. Downloads are paused.';
  static const cancelDownload = 'Cancel download';
  static const otherSongs = 'Other songs';

  // Nguồn
  static const addSource = 'Add another server';
  static const removeServer = 'Remove server';
  static const neverUpdated = 'Not updated yet';
  static const settings = 'Settings';

  // Cài đặt
  static const appearance = 'Appearance';
  static const light = 'Light';
  static const dark = 'Dark';
  static const system = 'System';
  static const playbackAndDownloads = 'Playback and downloads';
  static const prepareNext = 'Prepare the next song';
  static const prepareNextBody = 'No gap between songs';
  static const sendPlays = 'Send plays to the server';
  static const sendPlaysBody = 'Updates play counts on your server';
  static const storage = 'Storage';
  static const about = 'About';
  static const privacy = 'Privacy';
  static const privacyBody = 'What stays on your phone and what is sent';
  static const licenses = 'Open source licenses';
  static const privacyText =
      'This app has no account and no server of its own.\n\n'
      'Your server address and user name are stored in the app on this phone. '
      'Your password or API key is stored in the secure storage of your '
      'phone.\n\n'
      'If you allow it, the app reads the list of songs stored on this phone. '
      'The list stays on this phone, and the app never changes or deletes your '
      'files.\n\n'
      'The app counts the songs you play on this phone, to make lists such as '
      'Most played. The counts go to your server only if you turn on "Send '
      'plays to the server". When you mark a song from a server as a '
      'favourite, the app tells that server. Favourites among the songs on '
      'this phone stay on this phone.\n\n'
      'If you turn on "Find missing lyrics on LRCLIB", the app sends the '
      'title, artist, album and length of a song to lrclib.net when you open '
      'its lyrics. This is off until you turn it on.\n\n'
      'The app sends anonymous usage statistics to PostHog, an analytics '
      'service: when you open and leave the app, which of its screens you '
      'open, the app version, your phone model, Android version, language, '
      'time zone and mobile network, and a random ID made for this app. '
      'Your music, your library, your searches and your servers are never '
      'part of it.\n\n'
      'Apart from that, the app talks only to the music servers you add.\n\n'
      'Removing a server also deletes its library, downloads and sign-in from '
      'this phone.';

  static String songCount(int n) =>
      '${_grouped(n)} ${n == 1 ? 'song' : 'songs'}';
  static String folderSummary(int songs, int folders) => folders == 0
      ? songCount(songs)
      : '${songCount(songs)} in ${_grouped(folders)} '
            '${folders == 1 ? 'folder' : 'folders'}';
  static String moreFor(String name) => 'More options for $name';
  static String albumCount(int n) =>
      '${_grouped(n)} ${n == 1 ? 'album' : 'albums'}';
  static String playlistCount(int n) =>
      '${_grouped(n)} ${n == 1 ? 'playlist' : 'playlists'}';
  static String librarySummary(
    int songs, {
    required int servers,
    required bool hasPhone,
  }) => switch ((servers, hasPhone)) {
    (0, true) => '${songCount(songs)} on this phone',
    (_, true) => '${songCount(songs)} from ${servers + 1} sources',
    (> 1, false) => '${songCount(songs)} from $servers servers',
    _ => songCount(songs),
  };
  static String scanning(int songs) =>
      songs == 0 ? 'Scanning' : 'Scanning, ${songCount(songs)}';
  static String scanned(int songs, String when) =>
      '${songCount(songs)}, scanned $when';
  static String onlyFrom(String source) => 'Only songs from $source';
  static String syncing(int songs) =>
      songs == 0 ? 'Updating library' : 'Updating library, ${songCount(songs)}';
  static String disc(int n) => 'Disc $n';
  static String noResults(String query) => 'Nothing found for "$query".';
  static String waitingBody(String position) =>
      'Resumes on its own at $position';
  static String nextSong(String title) => 'Next song: $title';
  static String nextFrom(String label) => 'Next from $label';
  static String minutes(int n) => '$n minutes';
  static String sleepLeft(int minutes) =>
      minutes <= 1 ? '1 min left' : '$minutes min left';
  static String speedValue(double v) => '${v.toStringAsFixed(1)}×';
  static const dsdNotSupported = "This kind of DSD file can't be played.";
  static String skippedTrack(String title) => 'Could not play "$title".';
  static String selected(int n) => '${songCount(n)} selected';
  static String addTo(String name) => 'Add to $name';
  static String addN(int n) => n == 0 ? 'Add songs' : 'Add ${songCount(n)}';
  static String addedTo(String name) => 'Added to $name.';
  static String deletePlaylistBody(String name) =>
      '"$name" will be deleted from the server for all your devices.';
  static String deleteLocalPlaylistBody(String name) =>
      '"$name" will be deleted. The songs stay on this phone.';
  static String lastDays(int days) => 'Last $days days';
  static String top(int n) => 'Top $n';
  static String similarTo(String title) => 'Like "$title"';
  static String playCount(int n) => n == 1 ? '1 time' : '${_grouped(n)} times';
  static String trackNumber(int n, {int? disc}) =>
      disc == null ? '$n' : '$n, disc $disc';
  static String boosted(int decibels) => 'boost +$decibels dB';

  /// "+5 dB", "−1.5 dB", "0 dB".
  static String profileSummary(int filters, double preamp) =>
      '$filters ${filters == 1 ? 'filter' : 'filters'}, ${decibels(preamp)}';
  static String turnedDown(int decibels) =>
      'Turns the song down $decibels dB to make room';

  /// Không có đơn vị, cho chỗ hẹp: "+4.5", "1k".
  static String shortDecibels(double value) =>
      decibels(value).replaceFirst(' dB', '');
  static String shortFrequency(double hertz) =>
      frequency(hertz).replaceFirst(' Hz', '').replaceFirst(' kHz', 'k');
  static String decibels(double value) {
    final size = value.abs();
    final number = size == size.roundToDouble()
        ? '${size.round()}'
        : size.toStringAsFixed(1);
    if (number == '0' || number == '0.0') return '0 dB';
    return '${value < 0 ? '−' : '+'}$number dB';
  }

  /// "60 Hz", "3.6 kHz".
  static String frequency(double hertz) {
    if (hertz < 1000) return '${hertz.round()} Hz';
    final kilo = hertz / 1000;
    final number = kilo == kilo.roundToDouble() || kilo >= 10
        ? '${kilo.round()}'
        : kilo.toStringAsFixed(1);
    return '$number kHz';
  }

  static String musicSize(String size) => '$size of music';
  static String downloading(int done, int total) =>
      'Downloading $done of ${songCount(total)}';
  static String allChecked(int n) => '${songCount(n)}, all checked';
  static String partlyChecked(int n, int total) =>
      '$n of ${songCount(total)}, checked';
  static String incomplete(int n) =>
      n == 1 ? '1 song was incomplete' : '$n songs were incomplete';
  static String removeDownloadBody(String name) =>
      '"$name" will be removed from this phone. It stays on your server.';
  static String removeServerBody(String name) =>
      'The library, downloads and sign-in of "$name" will be deleted from '
      'this phone. Nothing changes on the server.';
  static String updated(String when) => 'updated $when';
  static String version(String v) => 'Version $v';

  static String _grouped(int n) =>
      n.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => ',');
}
