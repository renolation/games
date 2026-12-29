import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/audio/game_audio.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/core_di.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_popup.dart';
import '../../../core/widgets/reward_tiles.dart';
import '../../inventory/inventory_di.dart';
import '../mail_di.dart';

/// Mở thư. Mở ra là đã đọc; quà thì phải bấm nhận.
Future<void> showMail(BuildContext context, int id) {
  ProviderScope.containerOf(
    context,
    listen: false,
  ).read(mailControllerProvider).read(id);
  return showGamePopup<void>(
    context,
    title: AppStrings.mailRead,
    builder: (_) => _MailView(id),
  );
}

class _MailView extends ConsumerWidget {
  const _MailView(this.id);

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mail = ref.watch(mailboxProvider)[id];
    if (mail == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(mail.title, style: AppTextStyles.display(24)),
        Text(
          AppStrings.mailSender,
          style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(height: 10),
        Text(mail.text, style: AppTextStyles.body.copyWith(fontSize: 18)),
        if (!mail.reward.isEmpty) ...[
          const SizedBox(height: 14),
          Text(AppStrings.mailGift, style: AppTextStyles.display(20)),
          const SizedBox(height: 8),
          RewardTiles(ref.watch(rewardTilesProvider)(mail.reward)),
        ],
        const SizedBox(height: 18),
        Center(
          child: mail.hasGift
              ? GameButton(
                  AppStrings.mailClaim,
                  width: 170,
                  onPressed: () {
                    if (ref.read(mailControllerProvider).claim(id) != null) {
                      ref.read(gameAudioProvider).play(SoundEffect.reward);
                    }
                  },
                )
              : mail.reward.isEmpty
              ? GameButton(
                  AppStrings.done,
                  width: 170,
                  onPressed: () => Navigator.pop(context),
                )
              : Text(
                  AppStrings.claimed,
                  style: AppTextStyles.display(20, color: AppColors.good),
                ),
        ),
      ],
    );
  }
}
