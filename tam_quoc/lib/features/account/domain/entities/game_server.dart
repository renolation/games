import 'character.dart';

enum ServerStatus { fresh, open, busy, maintenance }

class GameServer {
  const GameServer({
    required this.id,
    required this.code,
    required this.name,
    this.status = ServerStatus.open,
    this.maintenanceUntil,
  });

  /// Server đầu tiên: nhân vật có từ trước khi có tài khoản thuộc về đây, và
  /// là nơi vào khi mất mạng ngay lần đầu.
  static const first = GameServer(id: 's1', code: 'S1', name: 'Đào Viên');

  final String id;

  /// Tên ngắn như `S1`.
  final String code;
  final String name;
  final ServerStatus status;
  final DateTime? maintenanceUntil;

  String get label => '$code · $name';
  bool get isDown => status == ServerStatus.maintenance;
}

/// Một server và nhân vật của người chơi ở đó, nếu có.
typedef ServerEntry = ({GameServer server, Character? character});
