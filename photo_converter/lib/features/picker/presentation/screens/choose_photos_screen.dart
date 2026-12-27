import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_strings.dart';
import '../../../../core/app_text_styles.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../conversion/domain/entities/source_photo.dart';
import '../../domain/entities/library_access.dart';
import '../../picker_di.dart';
import '../providers/library_provider.dart';
import '../widgets/access_page.dart';
import '../widgets/library_page.dart';

/// Explains the access first, then shows the library. Gives back the photos
/// that are selected at the end.
class ChoosePhotosScreen extends ConsumerStatefulWidget {
  const ChoosePhotosScreen({super.key, this.initial = const []});

  final List<SourcePhoto> initial;

  @override
  ConsumerState<ChoosePhotosScreen> createState() => _ChoosePhotosScreenState();
}

class _ChoosePhotosScreenState extends ConsumerState<ChoosePhotosScreen> {
  late final AppLifecycleListener _lifecycle;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (!_asking) ref.read(libraryProvider.notifier).refresh();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _request() async {
    if (_asking) return;
    _asking = true;
    await ref.read(libraryProvider.notifier).request();
    _asking = false;
  }

  Future<void> _pickWithoutAccess() async {
    if (_asking) return;
    _asking = true;
    try {
      final picked = await ref
          .read(photoPickerProvider)
          .pick(PhotoSource.picker);
      if (!mounted || picked == null || picked.isEmpty) return;
      Navigator.pop(context, [...widget.initial, ...picked]);
    } on PlatformException {
      if (mounted) showNote(context, AppStrings.somethingWrong);
    } finally {
      _asking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(libraryProvider);
    final value = library.value;
    if (value == null) {
      return AppPage(
        title: AppStrings.choosePhotos,
        bottom: [
          if (library.hasError) ...[
            PrimaryButton(
              AppStrings.tryAgain,
              onPressed: () => ref.invalidate(libraryProvider),
            ),
            SecondaryButton(
              AppStrings.pickWithoutAccess,
              onPressed: _pickWithoutAccess,
            ),
          ],
        ],
        children: [
          const SizedBox(height: 40),
          if (library.hasError)
            const Text(AppStrings.libraryFailed, style: AppTextStyles.body)
          else
            const Center(child: CircularProgressIndicator()),
        ],
      );
    }
    if (!value.isOpen) {
      final denied = value.access == LibraryAccess.denied;
      return AccessPage(
        denied: denied,
        onContinue: denied
            ? () => ref.read(photoPickerProvider).openSystemSettings()
            : _request,
        onPickWithoutAccess: _pickWithoutAccess,
      );
    }
    return LibraryPage(
      library: value,
      initial: widget.initial,
      onChooseMore: _request,
      onDone: (photos) => Navigator.pop(context, photos),
    );
  }
}
