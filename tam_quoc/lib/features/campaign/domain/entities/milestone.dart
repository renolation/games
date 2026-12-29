import '../../../../core/entities/reward.dart';
import 'campaign_progress.dart';

/// Quà nhận một lần khi qua một ải mốc của mức Thường.
typedef Milestone = ({int stage, Reward reward});

enum MilestoneStatus { waiting, ready, claimed }

extension MilestoneProgress on CampaignProgress {
  MilestoneStatus statusOf(Milestone milestone) =>
      claimedMilestones.contains(milestone.stage)
      ? MilestoneStatus.claimed
      : normalCleared >= milestone.stage
      ? MilestoneStatus.ready
      : MilestoneStatus.waiting;
}
