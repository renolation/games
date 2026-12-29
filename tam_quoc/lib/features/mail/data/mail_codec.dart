import '../../../core/entities/reward.dart';
import '../../../core/storage/game_save.dart';
import '../../../core/utils/json_reader.dart';
import '../domain/entities/mailbox.dart';

const mailSlice = SaveSlice<Mailbox>('mail', decode: _decode, encode: _encode);

Mailbox _decode(Map<String, Object?> json) {
  final mails = [
    for (final raw in json.readList<Map<String, Object?>>('mails'))
      Mail(
        id: raw.readInt('id'),
        title: raw.readString('title') ?? '',
        text: raw.readString('text') ?? '',
        sentAt: DateTime.fromMillisecondsSinceEpoch(raw.readInt('sentAt')),
        reward: Reward.fromJson(raw.readObject('reward')),
        isRead: raw.readBool('isRead', fallback: false),
        isClaimed: raw.readBool('isClaimed', fallback: false),
      ),
  ];
  // Số kế tiếp hỏng thì vẫn không được trùng mã với thư đang có.
  final top = mails.fold(0, (top, mail) => mail.id > top ? mail.id : top);
  final next = json.readInt('nextId');
  return Mailbox(mails: mails, nextId: next > top ? next : top + 1);
}

Map<String, Object?> _encode(Mailbox box) => {
  'nextId': box.nextId,
  'mails': [
    for (final mail in box.mails)
      {
        'id': mail.id,
        'title': mail.title,
        'text': mail.text,
        'sentAt': mail.sentAt.millisecondsSinceEpoch,
        'reward': mail.reward.toJson(),
        'isRead': mail.isRead,
        'isClaimed': mail.isClaimed,
      },
  ],
};
