import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/time/game_day.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/news_dot.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_tabs.dart';
import '../../../core/widgets/reward_popup.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../inventory/inventory_di.dart';
import '../domain/entities/mailbox.dart';
import '../mail_di.dart';
import 'mail_popup.dart';

/// Hộp Thư: quà gửi về và lời báo của game.
class MailScreen extends ConsumerStatefulWidget {
  const MailScreen({super.key});

  @override
  ConsumerState<MailScreen> createState() => _MailScreenState();
}

class _MailScreenState extends ConsumerState<MailScreen> {
  int _tab = 0;

  void _claimAll() {
    final count = ref.read(mailboxProvider).gifts.length;
    final reward = ref.read(mailControllerProvider).claimAll();
    if (reward == null) return;
    unawaited(
      showRewards(
        context,
        title: AppStrings.mailClaimAll,
        message: AppStrings.mailClaimed(count),
        tiles: ref.read(rewardTilesProvider)(reward),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final mails = ref.watch(mailboxProvider).mails;
    final gifts = mails.where((mail) => !mail.reward.isEmpty).toList();
    final notes = mails.where((mail) => mail.reward.isEmpty).toList();
    final groups = [mails, gifts, notes];
    final shown = groups[_tab];
    final hasGift = mails.any((mail) => mail.hasGift);
    final hasDone = mails.any((mail) => mail.isDone);
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(
        AppStrings.mailbox,
        trailing: [MoneyChips()],
      ),
      bottom: BackFooter(
        actions: [
          GameButton(
            AppStrings.mailClear,
            style: GameButtonStyle.teal,
            isSmall: true,
            width: 124,
            onPressed: hasDone
                ? ref.read(mailControllerProvider).clearDone
                : null,
          ),
          GameButton(
            AppStrings.mailClaimAll,
            isSmall: true,
            width: 124,
            onPressed: hasGift ? _claimAll : null,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Column(
          children: [
            PaperTabs(
              labels: [
                for (final (index, name) in AppStrings.mailTabs.indexed)
                  '$name (${groups[index].length})',
              ],
              current: _tab,
              onSelected: (tab) => setState(() => _tab = tab),
            ),
            Expanded(
              child: PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                child: Column(
                  children: [
                    Expanded(
                      child: shown.isEmpty
                          ? const Center(child: Text(AppStrings.mailEmpty))
                          : ListView.separated(
                              padding: EdgeInsets.zero,
                              itemCount: shown.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (_, index) => _MailRow(shown[index]),
                            ),
                    ),
                    Text(
                      AppStrings.mailKeep(Mailbox.keepFor.inDays),
                      style: AppTextStyles.body.copyWith(
                        fontSize: 15,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MailRow extends ConsumerWidget {
  const _MailRow(this.mail);

  final Mail mail;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final muted = AppTextStyles.body.copyWith(
      fontSize: 15,
      height: 1.2,
      color: AppColors.textMuted,
    );
    final days = ref.watch(todayProvider).daysSince(GameDay.of(mail.sentAt));
    return GameTap(
      onTap: () => unawaited(showMail(context, mail.id)),
      label: mail.title,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: mail.isDone
              ? const Color(0xFFD3C69F)
              : const Color(0xFFF8EDCB),
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.ink, width: 2),
        ),
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                GameIconView(
                  mail.isDone ? GameIcon.scroll : GameIcon.mail,
                  size: 40,
                ),
                if (!mail.isDone)
                  const Positioned(right: -4, top: -4, child: NewsDot()),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mail.title,
                    style: AppTextStyles.body.copyWith(
                      fontSize: 18,
                      height: 1.2,
                    ),
                  ),
                  Text(
                    mail.text,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: muted,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(AppStrings.daysAgo(days), style: muted),
                if (mail.hasGift) const GameIconView(GameIcon.gift, size: 26),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
