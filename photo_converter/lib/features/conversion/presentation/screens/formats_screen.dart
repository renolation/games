import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_strings.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/app_rows.dart';
import '../../../settings/settings_di.dart';
import '../../conversion_di.dart';
import '../../domain/entities/photo_format.dart';

class FormatsScreen extends ConsumerStatefulWidget {
  const FormatsScreen({super.key});

  @override
  ConsumerState<FormatsScreen> createState() => _FormatsScreenState();
}

class _FormatsScreenState extends ConsumerState<FormatsScreen> {
  late PhotoFormat _format = ref.read(settingsProvider).format;

  @override
  Widget build(BuildContext context) {
    // Until the phone has answered, HEIC is left out rather than taken back.
    final formats =
        ref.watch(writableFormatsProvider).value ??
        PhotoFormat.outputs.where((f) => f != PhotoFormat.heic);
    return AppPage(
      title: AppStrings.convertTo,
      bottom: [
        PrimaryButton(
          AppStrings.useFormat,
          onPressed: () {
            ref
                .read(settingsProvider.notifier)
                .change(ref.read(settingsProvider).copyWith(format: _format));
            Navigator.pop(context);
          },
        ),
      ],
      children: [
        for (final f in formats)
          ChoiceRow(
            title: f.label,
            detail: AppStrings.formatDetails[f.name]!,
            selected: f == _format,
            onTap: () => setState(() => _format = f),
          ),
      ],
    );
  }
}
