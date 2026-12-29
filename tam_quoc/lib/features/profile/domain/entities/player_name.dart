/// Luật đặt tên chúa công.
abstract final class PlayerName {
  static const minLength = 2;
  static const maxLength = 12;

  static bool isValid(String name) {
    final length = name.trim().runes.length;
    return length >= minLength && length <= maxLength;
  }
}
