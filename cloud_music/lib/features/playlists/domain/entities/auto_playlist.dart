/// Danh sách app tự làm từ thư viện. Không sửa tay được.
enum AutoPlaylist {
  favourites,
  recentlyAdded,
  mostPlayed,
  notPlayedLately;

  static const recentDays = 30;
  static const mostPlayedLimit = 50;
  static const quietDays = 182;
  static const longListLimit = 200;
}
