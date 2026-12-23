import 'package:material_ui/material_ui.dart';

import '../core/constants/app_routes.dart';
import '../features/ads/presentation/widgets/banner_ad_slot.dart';
import '../features/gameplay/presentation/screens/game_screen.dart';
import '../features/progression/presentation/screens/home_screen.dart';
import '../features/progression/presentation/screens/skins_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';

/// Nơi duy nhất biết màn hình của mọi feature, để các feature không phải
/// import presentation của nhau.
Route<void> onGenerateRoute(RouteSettings settings) {
  final Widget screen = switch (settings.name) {
    AppRoutes.game => const GameScreen(),
    AppRoutes.skins => const SkinsScreen(),
    AppRoutes.settings => const SettingsScreen(),
    _ => const HomeScreen(bottomBar: BannerAdSlot()),
  };
  return MaterialPageRoute<void>(settings: settings, builder: (_) => screen);
}
