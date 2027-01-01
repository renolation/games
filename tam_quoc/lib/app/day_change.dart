import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/arena/arena_di.dart';
import '../features/camp/camp_di.dart';
import '../features/campaign/campaign_di.dart';
import '../features/dispatch/dispatch_di.dart';
import '../features/mail/mail_di.dart';
import '../features/store/store_controller.dart';
import '../features/welfare/welfare_di.dart';

/// Việc phải làm khi mở app và mỗi khi sang ngày mới.
final dayChangeProvider = Provider<void Function()>(
  (ref) => () {
    ref.read(campControllerProvider).settle();
    ref.read(campaignControllerProvider).repairIdle();
    ref.read(dispatchControllerProvider).settle();
    ref.read(arenaControllerProvider).closeSeason();
    ref.read(welfareControllerProvider).startDay();
    ref.read(storeControllerProvider).startDay();
    ref.read(mailControllerProvider).clearOld();
  },
);
