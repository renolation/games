import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../../core/storage/key_value_store.dart';
import '../../domain/ad_chest.dart';
import '../../domain/daily_quests.dart';
import '../../domain/daily_streak.dart';
import '../../domain/entities/dailies_state.dart';
import '../../domain/repositories/dailies_repository.dart';

/// Lưu trạng thái hằng ngày dưới dạng một chuỗi JSON. Khi đọc, tự làm mới bộ
/// nhiệm vụ nếu bản lưu thuộc ngày hôm trước.
class StoredDailiesRepository implements DailiesRepository {
  StoredDailiesRepository(
    this._store, {
    required int today,
    required Random random,
  }) : _current = _read(_store, today, random) {
    // Ghi lại ngay khi mở để bộ nhiệm vụ của ngày cố định (không đổi mỗi lần mở
    // app trước khi có thay đổi nào khác). Một lần ghi mỗi lần mở là không đáng kể.
    _persist(_current);
  }

  static const _key = 'dailies.state';

  final KeyValueStore _store;
  final _changes = StreamController<DailiesState>.broadcast(sync: true);
  DailiesState _current;

  @override
  DailiesState get current => _current;

  @override
  Stream<DailiesState> get changes => _changes.stream;

  @override
  void save(DailiesState state) {
    if (state == _current) return;
    _current = state;
    _persist(state);
    _changes.add(state);
  }

  static DailiesState _read(KeyValueStore store, int today, Random random) {
    final raw = store.readString(_key);
    if (raw == null) return DailiesState.initial(today, random);
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final stored = DailiesState(
        quests: _questsFromJson(map),
        streak: DailyStreak(
          streak: (map['streak'] as num?)?.toInt() ?? 0,
          lastClaimDay: (map['streakDay'] as num?)?.toInt(),
        ),
        chest: AdChest(
          lastOpened: switch (map['chest']) {
            final num ms => DateTime.fromMillisecondsSinceEpoch(ms.toInt()),
            _ => null,
          },
        ),
      );
      return stored.rolledTo(today, random);
    } on Object catch (error) {
      debugPrint('Could not read dailies, starting fresh: $error');
      return DailiesState.initial(today, random);
    }
  }

  static DailyQuests _questsFromJson(Map<String, dynamic> map) {
    final day = (map['day'] as num).toInt();
    final byName = DailyQuestType.values.asNameMap();
    final quests = <DailyQuest>[
      for (final entry in (map['quests'] as List))
        if (entry is Map)
          if (byName[entry['t']] case final DailyQuestType type)
            DailyQuest(
              type,
              progress: (entry['p'] as num?)?.toInt() ?? 0,
              claimed: entry['c'] == true,
            ),
    ];
    if (quests.isEmpty) throw const FormatException('no quests');
    return DailyQuests(day: day, quests: quests);
  }

  void _persist(DailiesState state) {
    final map = {
      'day': state.quests.day,
      'quests': [
        for (final quest in state.quests.quests)
          {'t': quest.type.name, 'p': quest.progress, 'c': quest.claimed},
      ],
      'streak': state.streak.streak,
      'streakDay': state.streak.lastClaimDay,
      'chest': state.chest.lastOpened?.millisecondsSinceEpoch,
    };
    _store.write(_key, jsonEncode(map));
  }

  void dispose() => unawaited(_changes.close());
}
