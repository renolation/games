import '../../../../core/utils/text_normalizer.dart';
import 'track.dart';

/// Một thư mục có nhạc, dựng từ đường dẫn của các bài. Thư mục không có bài nào
/// thì không xuất hiện.
class MusicFolder {
  MusicFolder._(this.path, this._parents);

  /// Tên ổ nhớ của điện thoại trong `Track.path`.
  static const phone = 'phone';

  /// Như `Track.path`, không có tên file.
  final String path;
  final List<MusicFolder> _parents;
  final List<MusicFolder> _folders = [];
  final List<Track> _songs = [];

  /// Xếp theo tên.
  late final List<MusicFolder> folders = List.unmodifiable(
    _folders..sort((a, b) => compareNames(a.name, b.name)),
  );

  /// Bài nằm ngay trong thư mục này, xếp theo tên file.
  late final List<Track> songs = List.unmodifiable(
    _songs..sort((a, b) => compareNames(fileNameOf(a), fileNameOf(b))),
  );

  /// Mọi bài, kể cả trong thư mục con, đúng thứ tự trên màn hình.
  late final List<Track> allSongs = List.unmodifiable([
    for (final folder in folders) ...folder.allSongs,
    ...songs,
  ]);

  /// Số thư mục có bài ở bên trong, tính mọi tầng.
  late final int folderCount = folders.fold(
    0,
    (sum, folder) => sum + folder.folderCount + (folder.songs.isEmpty ? 0 : 1),
  );

  /// Từ ổ nhớ xuống tới thư mục chứa thư mục này.
  List<MusicFolder> get parents => _parents;
  bool get isVolume => _parents.isEmpty;
  bool get isPhone => path == phone || path.startsWith('$phone/');
  String get name => path.substring(path.lastIndexOf('/') + 1);

  /// Bài có mọi từ trong [query] ở tên file, tên bài hoặc ca sĩ.
  List<Track> search(String query) {
    final words = normalizeForSearch(query).split(' ');
    return [
      for (final song in allSongs)
        if (normalizeForSearch(
              '${fileNameOf(song)} ${song.title} ${song.artist}',
            )
            case final text when words.every(text.contains))
          song,
    ];
  }

  /// Các ổ nhớ, bộ nhớ của máy đứng trước.
  static List<MusicFolder> volumesOf(Iterable<Track> tracks) {
    final all = <String, MusicFolder>{};
    MusicFolder at(String path) {
      if (all[path] case final known?) return known;
      final slash = path.lastIndexOf('/');
      final parent = slash < 0 ? null : at(path.substring(0, slash));
      final folder = MusicFolder._(path, [...?parent?._parents, ?parent]);
      parent?._folders.add(folder);
      return all[path] = folder;
    }

    for (final track in tracks) {
      final path = track.path;
      final slash = path?.lastIndexOf('/') ?? -1;
      if (path != null && slash > 0) {
        at(path.substring(0, slash))._songs.add(track);
      }
    }
    return all.values.where((folder) => folder.isVolume).toList()..sort(
      (a, b) => a.isPhone == b.isPhone
          ? a.path.compareTo(b.path)
          : (a.isPhone ? -1 : 1),
    );
  }

  static MusicFolder? find(List<MusicFolder> volumes, String path) {
    var level = volumes;
    while (true) {
      final next = level
          .where((f) => path == f.path || path.startsWith('${f.path}/'))
          .firstOrNull;
      if (next == null || next.path == path) return next;
      level = next.folders;
    }
  }
}

String fileNameOf(Track track) {
  final path = track.path ?? track.title;
  return path.substring(path.lastIndexOf('/') + 1);
}

/// Tên hiện trong danh sách. File không có thông tin ca sĩ thì giữ cả đuôi, vì
/// tên file là thứ duy nhất để nhận ra nó.
String fileLabelOf(Track track) {
  final name = fileNameOf(track);
  final dot = name.lastIndexOf('.');
  return track.artist.isEmpty || dot <= 0 ? name : name.substring(0, dot);
}

final _pieces = RegExp(r'\d+|\D+');

/// Bỏ qua hoa thường và dấu, và số so theo giá trị: "2" đứng trước "10".
int compareNames(String a, String b) {
  final left = _pieces.allMatches(normalizeForSearch(a)).toList();
  final right = _pieces.allMatches(normalizeForSearch(b)).toList();
  for (var i = 0; i < left.length && i < right.length; i++) {
    final (x, y) = (left[i][0]!, right[i][0]!);
    final (m, n) = (BigInt.tryParse(x), BigInt.tryParse(y));
    final order = m != null && n != null ? m.compareTo(n) : x.compareTo(y);
    if (order != 0) return order;
  }
  final byLength = left.length.compareTo(right.length);
  return byLength != 0 ? byLength : a.compareTo(b);
}
