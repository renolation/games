/// Chữ thường, bỏ dấu, gộp khoảng trắng: "Mỹ Tâm" và "my tam" tìm ra nhau.
String normalizeForSearch(String input) {
  final buffer = StringBuffer();
  for (final char in input.toLowerCase().split('')) {
    final code = char.codeUnitAt(0);
    // Dấu tổ hợp đứng riêng (chuỗi dạng NFD).
    if (code >= 0x300 && code <= 0x36F) continue;
    buffer.write(_folded[char] ?? char);
  }
  return buffer.toString().replaceAll(_spaces, ' ').trim();
}

/// Khóa sắp xếp: như [normalizeForSearch] và bỏ mạo từ tiếng Anh ở đầu.
String sortKeyOf(String input) {
  final normalized = normalizeForSearch(input);
  final stripped = normalized.replaceFirst(_article, '');
  return stripped.isEmpty ? normalized : stripped;
}

final _spaces = RegExp(r'\s+');
final _article = RegExp(r'^(the|an|a) ');

final Map<String, String> _folded = {
  for (final MapEntry(key: base, value: variants) in const {
    'a': 'àáảãạăằắẳẵặâầấẩẫậäåāą',
    'c': 'çćčĉ',
    'd': 'đďð',
    'e': 'èéẻẽẹêềếểễệëēęě',
    'g': 'ğĝģ',
    'i': 'ìíỉĩịîïīıį',
    'l': 'łľļĺ',
    'n': 'ñńňņ',
    'o': 'òóỏõọôồốổỗộơờớởỡợöøōő',
    'r': 'řŕ',
    's': 'śšşșŝ',
    't': 'ťțţ',
    'u': 'ùúủũụưừứửữựûüūůűų',
    'y': 'ỳýỷỹỵÿ',
    'z': 'źžż',
    'ae': 'æ',
    'oe': 'œ',
    'ss': 'ß',
  }.entries)
    for (final variant in variants.split('')) variant: base,
};
