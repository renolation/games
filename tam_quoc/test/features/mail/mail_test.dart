import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/core/entities/game_resource.dart';
import 'package:tam_quoc/core/entities/resource_bag.dart';
import 'package:tam_quoc/core/entities/reward.dart';
import 'package:tam_quoc/features/mail/mail_di.dart';

import '../../support/fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProviderContainer game;
  late DateTime now;
  final gold = Reward(resources: ResourceBag({GameResource.gold: 100}));

  setUp(() async {
    rootBundle.clear();
    now = DateTime(2027, 1, 10, 9);
    game = ProviderContainer(
      overrides: [
        ...await testOverrides(),
        clockProvider.overrideWithValue(() => now),
      ],
    );
    addTearDown(game.dispose);
  });

  MailController mail() => game.read(mailControllerProvider);
  void send([Reward reward = Reward.none]) => game
      .read(gameSaveProvider.notifier)
      .commit(
        (draft) => mail().send(draft, title: 'a', text: 'b', reward: reward),
      );
  int count() => game.read(mailboxProvider).mails.length;

  test('nhận từng thư hay nhận tất cả đều chỉ được một lần', () {
    send(gold);
    send(gold);
    send(gold);
    final before = game.read(walletProvider)[GameResource.gold];
    expect(mail().claim(1)!.resources, gold.resources);
    expect(mail().claim(1), isNull);
    expect(mail().claimAll()!.resources[GameResource.gold], 200);
    expect(mail().claimAll(), isNull);
    expect(game.read(walletProvider)[GameResource.gold], before + 300);
    expect(game.read(hasMailProvider), isFalse);
  });

  test('xóa đã đọc và dọn thư cũ không bao giờ làm mất quà', () {
    send(gold);
    send();
    mail()
      ..read(1)
      ..read(2)
      ..clearDone();
    expect(game.read(mailboxProvider).mails.single.id, 1);
    now = now.add(const Duration(days: 400));
    mail().clearOld();
    expect(count(), 1);
    mail()
      ..claim(1)
      ..clearOld();
    expect(count(), 0);
  });

  test('lưu rồi đọc lại vẫn như cũ', () {
    send(gold);
    mail().read(1);
    final box = game.read(mailboxProvider);
    final again = mailSlice.decode(mailSlice.encode(box));
    expect(again.mails.single.reward.toJson(), gold.toJson());
    expect(again.mails.single.isRead, isTrue);
    expect(again.mails.single.sentAt, now);
    expect(again.nextId, 2);
  });
}
