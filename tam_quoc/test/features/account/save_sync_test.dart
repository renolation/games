import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/features/account/domain/entities/account_mode.dart';
import 'package:tam_quoc/features/account/domain/services/save_sync.dart';

void main() {
  test('bản phát hành không bao giờ dùng server giả', () {
    for (final flag in [true, false]) {
      expect(accountModeFor(testFlag: flag, isRelease: true), AccountMode.off);
    }
    expect(accountModeFor(testFlag: false, isRelease: false), AccountMode.off);
    expect(accountModeFor(testFlag: true, isRelease: false), AccountMode.test);
  });

  test('địa chỉ server phải là https, trừ máy đang thử', () {
    Uri? url(String raw, {bool isRelease = false}) =>
        apiUrlFor(raw, isRelease: isRelease);
    expect(url(''), isNull);
    expect(url('api.test'), isNull);
    expect(url('http://api.test'), isNull);
    expect(url('http://127.0.0.1:3000')?.port, 3000);
    expect(url('http://127.0.0.1:3000', isRelease: true), isNull);
    expect(url('http://localhost.evil.test'), isNull);
    final real = url('https://api.test', isRelease: true);
    expect(
      accountModeFor(testFlag: true, isRelease: true, apiUrl: real),
      AccountMode.live,
    );
  });

  test('chỉ hỏi người chơi khi cả hai bên cùng đổi', () {
    SyncStep step(
      int base,
      int remote, {
      bool isChanged = false,
      bool hasProgress = true,
    }) => decideSync(
      base: base,
      remote: remote,
      isChanged: isChanged,
      hasProgress: hasProgress,
    );
    // Server chưa có gì.
    expect(step(0, 0, isChanged: true), SyncStep.push);
    expect(step(0, 0, isChanged: true, hasProgress: false), SyncStep.none);
    expect(step(4, 0), SyncStep.push);
    // Server chưa đổi.
    expect(step(2, 2), SyncStep.none);
    expect(step(2, 2, isChanged: true), SyncStep.push);
    // Server mới hơn.
    expect(step(2, 3), SyncStep.pull);
    expect(step(2, 3, isChanged: true), SyncStep.ask);
    // Máy mới: chưa đồng bộ lần nào.
    expect(step(0, 3, isChanged: true, hasProgress: false), SyncStep.pull);
    expect(step(0, 3, isChanged: true), SyncStep.ask);
    // Server lùi về bản cũ thì không tự ghi đè.
    expect(step(5, 3), SyncStep.ask);
  });

  test('dấu của bản lưu đổi khi nội dung đổi', () {
    expect(digestOf('abc'), digestOf('abc'));
    expect(digestOf('abc'), isNot(digestOf('acb')));
    expect(digestOf(''), isNot(digestOf('a')));
  });
}
