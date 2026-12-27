import 'package:material_ui/material_ui.dart';

import '../../../../core/app_strings.dart';
import '../../../../core/app_text_styles.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/headline.dart';
import '../../../../core/widgets/app_rows.dart';

/// Says what the access is for, before the system asks.
class AccessPage extends StatelessWidget {
  const AccessPage({
    super.key,
    required this.denied,
    required this.onContinue,
    required this.onPickWithoutAccess,
  });

  /// The system no longer asks, only its settings help.
  final bool denied;
  final VoidCallback onContinue;
  final VoidCallback onPickWithoutAccess;

  @override
  Widget build(BuildContext context) => AppPage(
    bottom: [
      PrimaryButton(
        denied ? AppStrings.openSettings : AppStrings.continueLabel,
        onPressed: onContinue,
      ),
      SecondaryButton(
        AppStrings.pickWithoutAccess,
        onPressed: onPickWithoutAccess,
      ),
    ],
    children: [
      const SizedBox(height: 20),
      const Headline(AppStrings.accessTitle),
      const SizedBox(height: 14),
      Text(
        denied ? AppStrings.accessDenied : AppStrings.accessReason,
        style: AppTextStyles.body,
      ),
      const SizedBox(height: 10),
      const InfoRow(
        icon: Icons.check,
        title: AppStrings.accessFind,
        detail: AppStrings.accessFindDetail,
      ),
      const InfoRow(
        icon: Icons.check,
        title: AppStrings.accessKeep,
        detail: AppStrings.accessKeepDetail,
      ),
      const InfoRow(
        icon: Icons.check,
        title: AppStrings.accessTrash,
        detail: AppStrings.accessTrashDetail,
      ),
      const SizedBox(height: 18),
      const Text(AppStrings.accessPrivacy, style: AppTextStyles.body),
    ],
  );
}
