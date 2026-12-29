import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_popup.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/item_tile.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_row.dart';
import '../../../core/widgets/reward_popup.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../inventory/inventory_di.dart';
import '../ads_di.dart';
import '../domain/entities/video_offer.dart';
import '../domain/services/rewarded_video.dart';

/// Quà Video: người chơi tự bấm xem, xem hết thì nhận quà.
class VideosScreen extends ConsumerStatefulWidget {
  const VideosScreen({super.key});

  @override
  ConsumerState<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState extends ConsumerState<VideosScreen> {
  /// Quà đang đợi video.
  VideoGift? _watching;

  @override
  void initState() {
    super.initState();
    // Chỉ khi vào đây mới dùng mạng, nên ai không xem video thì chơi offline.
    unawaited(_prepare());
  }

  Future<void> _prepare() async {
    await ref.read(rewardedVideoProvider).prepare();
    if (mounted) setState(() {});
  }

  Future<void> _watch(VideoGift gift) async {
    setState(() => _watching = gift);
    final (:result, :reward) = await ref
        .read(videoControllerProvider)
        .watch(gift);
    if (!mounted) return;
    setState(() => _watching = null);
    if (reward != null) {
      await showRewards(context, tiles: ref.read(rewardTilesProvider)(reward));
    } else if (result == VideoResult.unavailable) {
      final again = await showVideoUnavailable(context);
      if (again && mounted) await _watch(gift);
    }
  }

  Future<void> _changePrivacy() async {
    await ref.read(rewardedVideoProvider).showPrivacyOptions();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final left = ref.watch(videosLeftProvider);
    final offers = ref.watch(videoOffersProvider);
    final total = left.values.fold(0, (sum, count) => sum + count);
    return PopScope(
      canPop: _watching == null,
      child: GameScaffold(
        background: GameBackground.room,
        header: const ScreenTitleBar(
          AppStrings.videoGifts,
          trailing: [MoneyChips()],
        ),
        bottom: const BackFooter(),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Column(
            children: [
              PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const GameIconView(GameIcon.video, size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppStrings.videoHow,
                            style: AppTextStyles.body.copyWith(fontSize: 18),
                          ),
                          Text(
                            AppStrings.videosLeft(total),
                            style: AppTextStyles.body.copyWith(
                              fontSize: 18,
                              color: AppColors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    for (final MapEntry(key: gift, value: count)
                        in left.entries)
                      _GiftRow(
                        gift,
                        offers[gift]!,
                        left: count,
                        isWatching: gift == _watching,
                        onWatch: _watching != null
                            ? null
                            : () => unawaited(_watch(gift)),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      AppStrings.videoFinePrint,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                    if (ref.watch(rewardedVideoProvider).needsPrivacyOptions)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: GameButton(
                          AppStrings.adPrivacy,
                          style: GameButtonStyle.teal,
                          width: 240,
                          onPressed: () => unawaited(_changePrivacy()),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Không trừ lượt khi lỗi. Trả về true khi người chơi muốn thử lại.
Future<bool> showVideoUnavailable(BuildContext context) async =>
    await showGamePopup<bool>(
      context,
      title: AppStrings.noVideo,
      builder: (_) => Column(
        children: [
          const GameIconView(GameIcon.video, size: 68),
          const SizedBox(height: 8),
          Text(
            AppStrings.videoFailed,
            textAlign: TextAlign.center,
            style: AppTextStyles.display(24),
          ),
          const SizedBox(height: 4),
          const Text(AppStrings.videoFailedHint, textAlign: TextAlign.center),
        ],
      ),
      actions: (context) => [
        GameButton(
          AppStrings.later,
          style: GameButtonStyle.teal,
          width: 120,
          onPressed: () => Navigator.pop(context),
        ),
        GameButton(
          AppStrings.tryAgain,
          width: 140,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    ) ??
    false;

class _GiftRow extends StatelessWidget {
  const _GiftRow(
    this.gift,
    this.offer, {
    required this.left,
    required this.isWatching,
    required this.onWatch,
  });

  final VideoGift gift;
  final VideoOffer offer;
  final int left;
  final bool isWatching;
  final VoidCallback? onWatch;

  @override
  Widget build(BuildContext context) {
    final fixed = offer.bounty.fixed.resources;
    final (resource, what) = switch (gift) {
      VideoGift.gold => (GameResource.gold, AppStrings.videoGold),
      VideoGift.order => (GameResource.recruitOrder, AppStrings.videoOrder),
      VideoGift.idle => (null, AppStrings.videoIdle),
      VideoGift.jade => (GameResource.jade, AppStrings.videoJade),
    };
    final amount = resource == null
        ? AppStrings.addHours(
            offer.bounty.idleMinutes ~/ Duration.minutesPerHour,
          )
        : AppStrings.amountOf(
            formatThousands(fixed[resource]),
            AppStrings.resource(resource),
          );
    return PaperRow(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          if (resource == null)
            const SizedBox(
              width: 50,
              child: GameIconView(GameIcon.chest, size: 44),
            )
          else
            ItemTile.resource(resource, fixed[resource], size: 50),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(what, style: AppTextStyles.body.copyWith(fontSize: 19)),
                Text(
                  AppStrings.videoAmount(amount, left),
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          if (left == 0)
            SizedBox(
              width: 104,
              child: Text(
                AppStrings.noTurns,
                textAlign: TextAlign.center,
                style: AppTextStyles.display(17, color: AppColors.teal),
              ),
            )
          else
            GameButton(
              isWatching ? AppStrings.videoLoading : AppStrings.see,
              style: GameButtonStyle.gold,
              width: 104,
              onPressed: onWatch,
            ),
        ],
      ),
    );
  }
}
