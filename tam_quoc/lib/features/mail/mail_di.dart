import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/entities/reward.dart';
import '../../core/storage/game_save.dart';
import '../inventory/inventory_di.dart';
import 'data/mail_codec.dart' as codec;
import 'domain/entities/mailbox.dart';

const mailSlice = codec.mailSlice;

final mailboxProvider = Provider<Mailbox>(
  (ref) => ref.watch(gameSaveProvider.select((save) => save.read(mailSlice))),
);

final hasMailProvider = Provider<bool>(
  (ref) => ref.watch(mailboxProvider).mails.any((mail) => !mail.isDone),
);

final mailControllerProvider = Provider<MailController>(MailController.new);

class MailController {
  MailController(this._ref);

  final Ref _ref;

  /// Gửi thư trong cùng lần lưu với việc sinh ra nó.
  void send(
    SaveDraft draft, {
    required String title,
    required String text,
    Reward reward = Reward.none,
  }) => draft.update(
    mailSlice,
    (box) => box.send(
      title: title,
      text: text,
      at: _ref.read(clockProvider)(),
      reward: reward,
    ),
  );

  void read(int id) => _update((box) => box.read(id));
  void clearDone() => _update((box) => box.clearDone());
  void clearOld() => _update((box) => box.clearOld(_ref.read(clockProvider)()));

  /// Nhận quà của một thư; null khi thư không còn quà.
  Reward? claim(int id) => _claim((mail) => mail.id == id);

  /// Nhận quà của mọi thư; null khi không có thư nào còn quà.
  Reward? claimAll() => _claim((_) => true);

  Reward? _claim(bool Function(Mail mail) test) =>
      _ref.read(gameSaveProvider.notifier).commit((draft) {
        final box = draft.read(mailSlice);
        final mails = box.gifts.where(test).toList();
        if (mails.isEmpty) return null;
        final total = mails.fold(Reward.none, (sum, mail) => sum + mail.reward);
        draft.write(
          mailSlice,
          mails.fold(box, (box, mail) => box.claim(mail.id)),
        );
        _ref.read(rewardGranterProvider).grant(draft, total);
        return total;
      });

  void _update(Mailbox Function(Mailbox box) change) => _ref
      .read(gameSaveProvider.notifier)
      .commit((draft) => draft.update(mailSlice, change));
}
