import 'package:material_ui/material_ui.dart';

import '../core/analytics/analytics.dart';
import '../core/app_routes.dart';
import '../core/app_strings.dart';
import '../features/conversion/domain/entities/source_photo.dart';
import '../features/conversion/presentation/screens/converting_screen.dart';
import '../features/conversion/presentation/screens/formats_screen.dart';
import '../features/conversion/presentation/screens/home_screen.dart';
import '../features/conversion/presentation/screens/report_screen.dart';
import '../features/conversion/presentation/screens/selected_screen.dart';
import '../features/limits/presentation/screens/limit_screen.dart';
import '../features/limits/presentation/screens/plans_screen.dart';
import '../features/picker/presentation/screens/choose_photos_screen.dart';
import '../features/settings/presentation/screens/options_screen.dart';
import 'app_theme.dart';

class PhotoConverterApp extends StatelessWidget {
  const PhotoConverterApp({super.key, this.builder});

  final TransitionBuilder? builder;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: AppStrings.appName,
    debugShowCheckedModeBanner: false,
    theme: buildAppTheme(),
    builder: builder,
    navigatorObservers: Analytics.screenObservers(),
    onGenerateRoute: buildRoute,
  );
}

Route<Object?>? buildRoute(RouteSettings route) {
  final argument = route.arguments;
  final photos = argument is List<SourcePhoto> ? argument : <SourcePhoto>[];
  Route<T> page<T>(Widget screen) =>
      MaterialPageRoute<T>(settings: route, builder: (_) => screen);
  return switch (route.name) {
    AppRoutes.home => page<void>(const HomeScreen()),
    AppRoutes.choosePhotos => page<List<SourcePhoto>>(
      ChoosePhotosScreen(initial: photos),
    ),
    AppRoutes.selected => page<void>(const SelectedScreen()),
    AppRoutes.formats => page<void>(const FormatsScreen()),
    AppRoutes.options => page<void>(const OptionsScreen()),
    AppRoutes.limit => page<int>(LimitScreen(photos: photos)),
    AppRoutes.plans => page<void>(const PlansScreen()),
    AppRoutes.converting => page<void>(const ConvertingScreen()),
    AppRoutes.report => page<void>(const ReportScreen()),
    _ => null,
  };
}
