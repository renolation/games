import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../../../core/storage/key_value_store.dart';
import '../../domain/daily_quest.dart';
import '../../domain/day_stamp.dart';
import '../../domain/entities/dailies_state.dart';
import '../../domain/repositories/dailies_repository.dart';
import '../../domain/run_report.dart';

/// Lưu trạng thái hằng ngày dưới dạng một chuỗi JSON. Tự sang ngày khi mở và
/// trước mỗi thao tác; thưởng chưa nhận của ngày cũ cộng qua [_grantCoins].
class StoredDailiesRepository implements DailiesRepository {
  StoredDailiesRepository(
    this._store, {
    required DateTime Function() clock,
    required Random random,
    required void Function(int coins) grantCoins,
  }) : _random = random,
       _current = _read(_store, random) {
    _clock = clock;
    _grantCoins = grantCoins;
    // Mở app: sang ngày (cộng thưởng cũ nếu có) và ghi lại để bộ việc của ngày
    // cố định, không đổi mỗi lần mở.
    _rollToToday(persistEvenIfSame: true);
  }

  static const _key = 'dailies.state';

  final KeyValueStore _store;
  late final DateTime Function() _clock;
  final Random _random;
  late final void Function(int coins) _grantCoins;
  final _changes = StreamController<DailiesState>.broadcast(sync: true);
  DailiesState _current;

  int get _today => epochDay(_clock());

  @override
  DailiesState get current => _current;

  @override
  Stream<DailiesState> get changes => _changes.stream;

  @override
  void recordRun(RunReport report) {
    _rollToToday();
    _apply(_current.recordRun(report));
  }

  @override
  int claimQuest(int index) {
    _rollToToday();
    final (next, reward) = _current.claim(index);
    if (reward == 0) return 0;
    _apply(next);
    _grantCoins(reward);
    return reward;
  }

  @override
  int claimChest({required bool withVideo}) {
    _rollToToday();
    final (next, reward) = _current.claimChest(withVideo: withVideo);
    if (reward == 0) return 0;
    _apply(next);
    _grantCoins(reward);
    return reward;
  }

  /// Sang ngày hôm nay nếu cần, cộng thưởng cũ chưa nhận.
  void _rollToToday({bool persistEvenIfSame = false}) {
    final rolled = _current.rolledTo(_today, _random);
    if (rolled.autoCoins > 0) _grantCoins(rolled.autoCoins);
    if (!identical(rolled.state, _current)) {
      _apply(rolled.state);
    } else if (persistEvenIfSame) {
      _persist(_current);
    }
  }

  void _apply(DailiesState next) {
    _current = next;
    _persist(next);
    _changes.add(next);
  }

  static DailiesState _read(KeyValueStore store, Random random) {
    final raw = store.readString(_key);
    // Chưa có dữ liệu: dùng ngày 0, để lần sang-ngày đầu tiên rút bộ của hôm nay.
    if (raw == null) return DailiesState.initial(0, random);
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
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
      // Phải đúng ba việc, mỗi nhóm một việc; dữ liệu cũ (bản điểm danh/rương)
      // không thoả thì coi như chưa có, lần sang-ngày sẽ rút bộ mới.
      final groups = quests.map((quest) => quest.type.group).toSet();
      if (quests.length != QuestGroup.values.length ||
          groups.length != QuestGroup.values.length) {
        throw const FormatException('quests do not cover all groups');
      }
      return DailiesState(
        day: (map['day'] as num).toInt(),
        quests: quests,
        chestClaimed: map['chest'] == true,
      );
    } on Object catch (error) {
      debugPrint('Could not read dailies, starting fresh: $error');
      return DailiesState.initial(0, random);
    }
  }

  void _persist(DailiesState state) {
    _store.write(
      _key,
      jsonEncode({
        'day': state.day,
        'quests': [
          for (final quest in state.quests)
            {'t': quest.type.name, 'p': quest.progress, 'c': quest.claimed},
        ],
        'chest': state.chestClaimed,
      }),
    );
  }

  void dispose() => unawaited(_changes.close());
}
