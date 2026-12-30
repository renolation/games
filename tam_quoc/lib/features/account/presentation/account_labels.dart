import 'package:flutter/painting.dart';

import '../../../core/constants/account_strings.dart';
import '../../campaign/domain/entities/stage.dart';
import '../account_controller.dart';
import '../domain/entities/game_server.dart';

String stageText(int cleared) => cleared == 0
    ? AccountStrings.noStage
    : AccountStrings.stage(Stage.labelOf(cleared));

String _two(int value) => value.toString().padLeft(2, '0');

String clockText(DateTime time) => '${_two(time.hour)}:${_two(time.minute)}';

/// Máy chạy lùi giờ thì coi như vừa xong.
String timeText(DateTime time, {required DateTime now}) {
  final minutes = now.difference(time).inMinutes;
  if (minutes < 1) return AccountStrings.justNow;
  if (minutes < 60) return AccountStrings.minutesAgo(minutes);
  // Tính theo ngày lịch; UTC để không lệch khi đổi giờ mùa hè.
  final days = DateTime.utc(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime.utc(time.year, time.month, time.day)).inDays;
  return switch (days) {
    0 => AccountStrings.today(clockText(time)),
    1 => AccountStrings.yesterday(clockText(time)),
    _ => AccountStrings.daysAgo(days),
  };
}

String statusText(GameServer server) => switch (server.status) {
  ServerStatus.fresh => AccountStrings.fresh,
  ServerStatus.open => AccountStrings.open,
  ServerStatus.busy => AccountStrings.busy,
  ServerStatus.maintenance => switch (server.maintenanceUntil) {
    null => AccountStrings.down,
    final until => AccountStrings.downUntil(clockText(until)),
  },
};

Color statusColor(ServerStatus status) => switch (status) {
  ServerStatus.fresh || ServerStatus.open => const Color(0xFF4E9A5B),
  ServerStatus.busy => const Color(0xFFD9752B),
  ServerStatus.maintenance => const Color(0xFF8A8578),
};

/// 10482207 -> `1048 2207`.
String codeText(String code) =>
    code.length == 8 ? '${code.substring(0, 4)} ${code.substring(4)}' : code;

/// Null khi không có gì cần báo.
String? problemText(AccountResult result) => switch (result) {
  AccountResult.offline => AccountStrings.offline,
  AccountResult.maintenance => AccountStrings.maintenance,
  AccountResult.appTooOld => AccountStrings.appTooOld,
  AccountResult.done ||
  AccountResult.alone ||
  AccountResult.busy ||
  AccountResult.clash => null,
};
