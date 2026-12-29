import '../../../../core/entities/reward.dart';

/// Một lá thư do máy gửi: quà chưa kịp nhận hoặc lời báo.
class Mail {
  const Mail({
    required this.id,
    required this.title,
    required this.text,
    required this.sentAt,
    this.reward = Reward.none,
    this.isRead = false,
    this.isClaimed = false,
  });

  final int id;
  final String title;
  final String text;
  final DateTime sentAt;
  final Reward reward;
  final bool isRead;
  final bool isClaimed;

  bool get hasGift => !reward.isEmpty && !isClaimed;

  /// Không còn gì để làm với thư này.
  bool get isDone => isRead && !hasGift;

  Mail copyWith({bool? isRead, bool? isClaimed}) => Mail(
    id: id,
    title: title,
    text: text,
    sentAt: sentAt,
    reward: reward,
    isRead: isRead ?? this.isRead,
    isClaimed: isClaimed ?? this.isClaimed,
  );
}

/// Hộp thư, thư mới đứng đầu. Bất biến.
class Mailbox {
  const Mailbox({this.mails = const [], this.nextId = 1});

  /// Thư đã xem xong thì giữ chừng này. Thư còn quà không tự mất.
  static const keepFor = Duration(days: 30);

  final List<Mail> mails;
  final int nextId;

  Mail? operator [](int id) => mails.where((mail) => mail.id == id).firstOrNull;

  Iterable<Mail> get gifts => mails.where((mail) => mail.hasGift);

  Mailbox send({
    required String title,
    required String text,
    required DateTime at,
    Reward reward = Reward.none,
  }) => Mailbox(
    nextId: nextId + 1,
    mails: [
      Mail(id: nextId, title: title, text: text, sentAt: at, reward: reward),
      ...mails,
    ],
  );

  Mailbox read(int id) => _change(id, (mail) => mail.copyWith(isRead: true));

  Mailbox claim(int id) =>
      _change(id, (mail) => mail.copyWith(isRead: true, isClaimed: true));

  Mailbox clearDone() => _keep((mail) => !mail.isDone);

  Mailbox clearOld(DateTime now) =>
      _keep((mail) => !mail.isDone || now.difference(mail.sentAt) < keepFor);

  Mailbox _change(int id, Mail Function(Mail mail) change) => Mailbox(
    nextId: nextId,
    mails: [for (final mail in mails) mail.id == id ? change(mail) : mail],
  );

  Mailbox _keep(bool Function(Mail mail) test) =>
      Mailbox(nextId: nextId, mails: mails.where(test).toList());
}
