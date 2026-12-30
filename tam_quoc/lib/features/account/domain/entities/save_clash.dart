import '../services/account_api.dart';
import 'character.dart';

/// Máy và server cùng đổi từ lần đồng bộ trước, chờ người chơi chọn.
typedef SaveClash = ({String serverId, Character local, CloudSave remote});

/// Bản không được chọn, cất trên máy để lấy lại.
class KeptSave {
  const KeptSave({
    required this.payload,
    required this.character,
    required this.keptAt,
  });

  static const _life = Duration(days: 30);

  /// Nhiều hơn thì bỏ bản cũ nhất, để kho của máy không phình ra.
  static const most = 3;

  final String payload;
  final Character character;
  final DateTime keptAt;

  bool isAlive(DateTime now) => now.difference(keptAt) < _life;
}
