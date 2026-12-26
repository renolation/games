import 'dart:convert';

import 'equalizer_filter.dart';

/// Đường chỉnh cho một mẫu tai nghe, đọc từ file `ParametricEQ.txt` của AutoEq.
class HeadphoneProfile {
  const HeadphoneProfile({
    required this.name,
    required this.preampDb,
    required this.filters,
  });

  /// Tên cũng là khóa: nhập lại cùng tên thì thay bản cũ.
  final String name;
  final double preampDb;
  final List<EqualizerFilter> filters;

  static const _maxFilters = 32;
  static const _maxNameLength = 80;

  /// Ném [FormatException] khi có dòng không hiểu: bỏ qua một bộ lọc thì tiếng
  /// sai mà người dùng không biết.
  factory HeadphoneProfile.parse(String fileName, String text) {
    double? preamp;
    final filters = <EqualizerFilter>[];
    for (final raw in text.replaceFirst('\uFEFF', '').split(_lineBreak)) {
      final line = raw.trim();
      if (_preamp.firstMatch(line) case final match?) {
        preamp = _number(match[1]!, -40, 20);
      } else if (_filter.firstMatch(line) case final match?) {
        final rest = match[1]!;
        if (_off.hasMatch(rest)) continue;
        final parts = _settings.firstMatch(rest);
        if (parts == null) throw FormatException('Unknown filter', line);
        final shape = _shapes[parts[1]!.toUpperCase()]!;
        if (parts[4] == null && shape == FilterShape.peak) {
          throw FormatException('No Q', line);
        }
        filters.add(
          EqualizerFilter(
            shape,
            _number(parts[2]!, 10, 24000),
            _number(parts[3]!, -40, 40),
            parts[4] == null ? 0.71 : _number(parts[4]!, 0.05, 50),
          ),
        );
      }
    }
    if (filters.isEmpty || filters.length > _maxFilters) {
      throw const FormatException('Not a parametric equalizer file');
    }
    return HeadphoneProfile(
      name: _nameOf(fileName),
      preampDb: preamp ?? 0,
      filters: filters,
    );
  }

  static final _lineBreak = RegExp(r'\r\n|\r|\n');
  static const _decimal = r'([+\-−]?\d+(?:[.,]\d+)?)';
  static final _preamp = RegExp(
    '^Preamp\\s*:\\s*$_decimal\\s*(?:dB)?\$',
    caseSensitive: false,
  );
  static final _filter = RegExp(
    r'^Filter\s*\d*\s*:\s*(.*)$',
    caseSensitive: false,
  );
  static final _off = RegExp(r'^OFF\b|^ON\s+None\b', caseSensitive: false);
  static final _settings = RegExp(
    '^ON\\s+(PK|PEQ|LSC|LSQ|LS|HSC|HSQ|HS)\\s+Fc\\s+$_decimal\\s*Hz'
    '\\s+Gain\\s+$_decimal\\s*dB(?:\\s+Q\\s+$_decimal)?\$',
    caseSensitive: false,
  );
  static const _shapes = {
    'PK': FilterShape.peak,
    'PEQ': FilterShape.peak,
    'LS': FilterShape.lowShelf,
    'LSC': FilterShape.lowShelf,
    'LSQ': FilterShape.lowShelf,
    'HS': FilterShape.highShelf,
    'HSC': FilterShape.highShelf,
    'HSQ': FilterShape.highShelf,
  };

  static double _number(String text, double min, double max) {
    final value = double.parse(
      text.replaceFirst(',', '.').replaceFirst('−', '-'),
    );
    if (value < min || value > max) throw FormatException('Out of range', text);
    return value;
  }

  /// "Mira One ParametricEQ.txt" thành "Mira One".
  static String _nameOf(String fileName) {
    final name = fileName
        .replaceFirst(RegExp(r'\.txt$', caseSensitive: false), '')
        .replaceFirst(
          RegExp(
            r'[\s_\-]*Parametric\s?EQ(?:\s*\(\d+\))?$',
            caseSensitive: false,
          ),
          '',
        )
        .trim();
    if (name.isEmpty) return 'Headphones';
    return name.length > _maxNameLength
        ? String.fromCharCodes(name.runes.take(_maxNameLength))
        : name;
  }

  static String encodeAll(List<HeadphoneProfile> profiles) => jsonEncode([
    for (final profile in profiles)
      {
        'name': profile.name,
        'preamp': profile.preampDb,
        'filters': [for (final f in profile.filters) f.toNumbers()],
      },
  ]);

  /// Mục nào hỏng thì bỏ mục đó.
  static List<HeadphoneProfile> decodeAll(String? text) {
    if (text == null) return const [];
    final Object? json;
    try {
      json = jsonDecode(text);
    } on FormatException {
      return const [];
    }
    return [
      if (json is List)
        for (final item in json)
          if (item case {
            'name': final String name,
            'preamp': final num preamp,
            'filters': final List<Object?> filters,
          })
            HeadphoneProfile(
              name: name,
              preampDb: preamp.toDouble(),
              filters: [
                for (final filter in filters)
                  ?EqualizerFilter.fromNumbers(filter),
              ],
            ),
    ];
  }
}
