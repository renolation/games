import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/entities/game_feature.dart';
import '../arena/arena_di.dart';
import '../campaign/campaign_di.dart';
import '../mail/mail_di.dart';
import '../quests/quests_di.dart';
import '../tower/domain/entities/tower.dart';
import '../tower/tower_di.dart';
import '../trials/trials_di.dart';
import '../welfare/welfare_di.dart';

/// Còn lượt leo tháp hôm nay.
final hasTowerNewsProvider = Provider<bool>(
  (ref) =>
      ref.watch(featureOpenProvider(GameFeature.tower)) &&
      ref.watch(towerProvider) < TowerRules.floors &&
      ref.watch(towerTurnsProvider) > 0,
);

/// Còn lượt võ đài hôm nay.
final hasArenaNewsProvider = Provider<bool>(
  (ref) =>
      ref.watch(featureOpenProvider(GameFeature.arena)) &&
      ref.watch(arenaTurnsProvider) > 0,
);

/// Thành Chính có việc mới, ngoài phần chiêu mộ.
final hasCityNewsProvider = Provider<bool>(
  (ref) =>
      ref.watch(hasTowerNewsProvider) ||
      ref.watch(hasArenaNewsProvider) ||
      ref.watch(hasTrialsNewsProvider) ||
      ref.watch(hasQuestNewsProvider) ||
      ref.watch(hasWelfareNewsProvider) ||
      ref.watch(hasLoginGiftProvider) ||
      ref.watch(hasMailProvider),
);
