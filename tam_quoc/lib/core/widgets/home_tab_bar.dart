import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'game_tab_bar.dart';
import 'game_toast.dart';

/// Khu đang mở ở màn chính.
final homeTabProvider = NotifierProvider<HomeTabController, GameTab>(
  HomeTabController.new,
);

class HomeTabController extends Notifier<GameTab> {
  @override
  GameTab build() => GameTab.campaign;

  void open(GameTab tab) => state = tab;
}

/// Lời báo của khu còn khóa. App nối với tiến độ ải.
final homeLocksProvider = Provider<Map<GameTab, String>>((ref) => const {});

/// Khu có việc mới. App gom từ các feature.
final homeNewsProvider = Provider<Set<GameTab>>((ref) => const {});

/// Thanh năm khu, dùng chung cho năm màn gốc.
class HomeTabBar extends ConsumerWidget {
  const HomeTabBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locks = ref.watch(homeLocksProvider);
    return GameTabBar(
      current: ref.watch(homeTabProvider),
      news: ref.watch(homeNewsProvider),
      locked: locks.keys.toSet(),
      onSelected: (tab) {
        final lock = locks[tab];
        if (lock != null) return showGameToast(context, lock);
        ref.read(homeTabProvider.notifier).open(tab);
      },
    );
  }
}
