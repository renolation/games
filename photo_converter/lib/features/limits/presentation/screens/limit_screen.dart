import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/app_strings.dart';
import '../../../../core/app_text_styles.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/headline.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../../../conversion/domain/entities/source_photo.dart';
import '../../domain/batch_allowance.dart';
import '../../domain/limit_config.dart';
import '../../domain/services/rewarded_ads.dart';
import '../../limits_di.dart';
import '../widgets/offer_card.dart';

/// Shown when a batch is larger than what is free now. Gives back how many
/// photos to convert.
class LimitScreen extends ConsumerStatefulWidget {
  const LimitScreen({super.key, required this.photos});

  final List<SourcePhoto> photos;

  @override
  ConsumerState<LimitScreen> createState() => _LimitScreenState();
}

class _LimitScreenState extends ConsumerState<LimitScreen> {
  bool _adOpen = false;

  /// Whether points were earned here. They are no welcome gift any more.
  bool _earned = false;

  @override
  void initState() {
    super.initState();
    if (ref.read(planProvider) == null) {
      unawaited(ref.read(rewardedAdsProvider).prepare());
    }
  }

  Future<void> _watchAd() async {
    if (_adOpen) return;
    setState(() => _adOpen = true);
    final outcome = await ref.read(rewardedAdsProvider).show();
    if (outcome == AdOutcome.rewarded) {
      await ref.read(pointsProvider.notifier).addAdReward();
      _earned = true;
    }
    if (!mounted) return;
    setState(() => _adOpen = false);
    switch (outcome) {
      case AdOutcome.rewarded:
        break;
      case AdOutcome.closedEarly:
        showNote(context, AppStrings.adClosedEarly);
      case AdOutcome.unavailable:
        showNote(context, AppStrings.noAd);
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = ref.watch(pointsProvider);
    final unlimited = ref.watch(planProvider) != null;
    final allowance = BatchAllowance.of(
      photos: widget.photos.length,
      points: points,
      unlimited: unlimited,
    );
    final cheapest = ref
        .watch(plansProvider)
        .value
        ?.fold(
          null as ({double raw, String price})?,
          (best, plan) => best == null || plan.rawPrice < best.raw
              ? (raw: plan.rawPrice, price: plan.price)
              : best,
        );
    final isWelcome = points == LimitConfig.welcomePoints && !_earned;
    void convert() => Navigator.pop(context, allowance.allowed);
    return AppPage(
      title: AppStrings.photoCount(widget.photos.length),
      bottom: [
        if (allowance.isComplete)
          PrimaryButton(
            AppStrings.convertNow(allowance.allowed),
            onPressed: convert,
          )
        else
          SecondaryButton(
            allowance.usesPoints
                ? AppStrings.convertNow(allowance.allowed)
                : AppStrings.convertFree(allowance.allowed),
            onPressed: _adOpen ? null : convert,
          ),
      ],
      children: [
        const SizedBox(height: 4),
        ThumbStrip([
          for (final p in widget.photos.take(ThumbStrip.count))
            (p.uri, p.format?.label ?? ''),
        ]),
        const SizedBox(height: 28),
        Headline(
          unlimited
              ? AppStrings.planActive
              : isWelcome
              ? AppStrings.welcomePoints(points)
              : AppStrings.pointsLeft(points),
          announceChanges: true,
        ),
        const SizedBox(height: 12),
        Text(
          unlimited
              ? AppStrings.planActiveDetail
              : allowance.isComplete
              ? AppStrings.enoughPoints
              : AppStrings.pointsNeeded(
                  widget.photos.length,
                  allowance.missingPoints,
                  hasSome: points > 0,
                ),
          style: AppTextStyles.body,
        ),
        const SizedBox(height: 20),
        if (!allowance.isComplete) ...[
          OfferCard(
            icon: Icons.play_arrow_outlined,
            title: AppStrings.watchAd,
            detail: _adOpen ? AppStrings.adLoading : AppStrings.watchAdReward,
            isPrimary: true,
            onTap: _adOpen ? null : _watchAd,
          ),
          const SizedBox(height: 10),
          OfferCard(
            icon: Icons.check,
            title: AppStrings.goUnlimited,
            detail: cheapest == null
                ? AppStrings.goUnlimitedDetail
                : AppStrings.goUnlimitedFrom(cheapest.price),
            onTap: _adOpen
                ? null
                : () => Navigator.pushNamed(context, AppRoutes.plans),
          ),
        ],
      ],
    );
  }
}
