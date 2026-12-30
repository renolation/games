/// Việc phải làm để máy và server giống nhau.
enum SyncStep { none, push, pull, ask }

/// Không bao giờ chọn thay người chơi khi cả hai bên đều có thay đổi.
///
/// [base] là số bản của lần đồng bộ trước, 0 khi chưa lần nào. [remote] là số
/// bản trên server, 0 khi server chưa có.
SyncStep decideSync({
  required int base,
  required int remote,
  required bool isChanged,
  required bool hasProgress,
}) {
  if (remote == 0) return hasProgress ? SyncStep.push : SyncStep.none;
  if (base == remote) return isChanged ? SyncStep.push : SyncStep.none;
  // Máy chỉ có bản trống vừa tạo.
  if (base == 0 && !hasProgress) return SyncStep.pull;
  return isChanged || base > remote ? SyncStep.ask : SyncStep.pull;
}

/// Dấu của một bản lưu, giống nhau giữa các lần mở app và các bản Dart, khác
/// với `hashCode`. Chỉ để biết có đổi hay không.
int digestOf(String text) {
  var hash = 0x811c9dc5;
  for (final unit in text.codeUnits) {
    hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
  }
  return hash;
}
