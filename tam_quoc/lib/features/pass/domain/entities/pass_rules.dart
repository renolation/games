import '../../../../core/entities/bounty.dart';
import '../../../../core/entities/reward.dart';
import '../../../../core/time/game_day.dart';
import 'pass_buff.dart';
import 'pass_effect.dart';
import 'pass_node.dart';

class PassStage {
  const PassStage({
    required this.name,
    required this.bossId,
    required this.power,
    required this.merit,
    required this.gift,
  });

  final String name;
  final String bossId;

  /// Sức địch, so với lực chiến lúc khởi hành.
  final double power;

  /// Quân công mỗi chặng qua được.
  final int merit;

  /// Quà thêm khi hạ trùm.
  final Reward gift;
}

/// Một món trong Đổi Quân Công, mỗi tuần mua tối đa [limit] lần.
class PassOffer {
  const PassOffer({
    required this.key,
    required this.bounty,
    required this.price,
    required this.limit,
  });

  final String key;
  final Bounty bounty;
  final int price;
  final int limit;
}

typedef MerchantGood = ({int price, PassEffect effect});

class PassRules {
  const PassRules({
    required this.periodDays,
    required this.rerolls,
    required this.restHeal,
    required this.restRevive,
    required this.stages,
    required this.elitePower,
    required this.bossPower,
    required this.tierOdds,
    required this.merchant,
    required this.shop,
    required this.buffs,
    required this.events,
  });

  /// Số tầng của mỗi quan, tầng cuối là trùm.
  static const layers = 6;

  final int periodDays;
  final int rerolls;
  final int restHeal;
  final int restRevive;
  final List<PassStage> stages;
  final double elitePower;
  final double bossPower;

  /// Tỉ lệ ba bậc bùa sau từng loại trận.
  final Map<NodeKind, List<int>> tierOdds;
  final List<MerchantGood> merchant;
  final List<PassOffer> shop;
  final Map<String, PassBuff> buffs;
  final List<PassEvent> events;

  int get totalSteps => stages.length * layers;

  int periodOf(GameDay day) => day.number ~/ periodDays;

  /// Ngày mở chuyến kế tiếp.
  GameDay nextPeriodOf(GameDay day) =>
      GameDay((periodOf(day) + 1) * periodDays);
}
