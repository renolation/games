import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../shared/widgets/layout.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        children: [
          const DetailTopBar(),
          const ScreenHeader(title: AppStrings.privacy),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              screenPadding,
              4,
              screenPadding,
              24,
            ),
            child: Text(
              AppStrings.privacyText,
              style: Theme.of(context).textTheme.bodyLarge
                  ?.copyWith(height: 1.5),
            ),
          ),
        ],
      ),
    ),
  );
}
