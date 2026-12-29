import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/widgets/game_tab_bar.dart';
import '../core/widgets/home_tab_bar.dart';
import '../features/camp/presentation/camp_screen.dart';
import '../features/campaign/presentation/campaign_screen.dart';
import '../features/city/presentation/city_screen.dart';
import '../features/heroes/presentation/heroes_screen.dart';
import '../features/inventory/presentation/bag_screen.dart';

/// Màn gốc: năm khu đổi qua lại bằng thanh dưới.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(homeTabProvider)) {
        GameTab.city => const CityScreen(),
        GameTab.heroes => const HeroesScreen(isTab: true),
        GameTab.bag => const BagScreen(),
        GameTab.camp => const CampScreen(),
        GameTab.campaign => const CampaignScreen(),
      };
}
