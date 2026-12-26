import 'package:material_ui/material_ui.dart';

import '../core/constants/app_routes.dart';
import '../features/ads/presentation/widgets/banner_ad_slot.dart';
import '../features/dailies/presentation/screens/daily_quests_screen.dart';
import '../features/gameplay/presentation/screens/first_weapon_screen.dart';
import '../features/gameplay/presentation/screens/game_screen.dart';
import '../features/gameplay/presentation/screens/maps_screen.dart';
import '../features/progression/presentation/screens/characters_screen.dart';
import '../features/progression/presentation/screens/home_screen.dart';
import '../features/progression/presentation/screens/upgrades_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import 'fade_route.dart';

/// Nơi duy nhất biết màn hình của mọi feature, để các feature không phải
/// import presentation của nhau.
Route<void> onGenerateRoute(RouteSettings settings) {
  final Widget screen = switch (settings.name) {
    AppRoutes.game => const GameScreen(),
    AppRoutes.maps => const MapsScreen(),
    AppRoutes.dailyQuests => const DailyQuestsScreen(),
    AppRoutes.upgrades => const UpgradesScreen(),
    AppRoutes.characters => const CharactersScreen(),
    AppRoutes.weapons => const FirstWeaponScreen(),
    AppRoutes.settings => const SettingsScreen(),
    _ => const HomeScreen(bottomBar: BannerAdSlot()),
  };
  return FadePageRoute<void>(settings: settings, builder: (_) => screen);
}
