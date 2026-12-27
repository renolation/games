import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_routes.dart';
import '../../../../core/app_strings.dart';
import '../../../../core/app_text_styles.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/photo_thumb.dart';
import '../providers/batch_provider.dart';
import '../widgets/progress_segments.dart';

class ConvertingScreen extends ConsumerStatefulWidget {
  const ConvertingScreen({super.key});

  @override
  ConsumerState<ConvertingScreen> createState() => _ConvertingScreenState();
}

class _ConvertingScreenState extends ConsumerState<ConvertingScreen> {
  @override
  void initState() {
    super.initState();
    // A tiny batch can be over before this screen starts to listen.
    WidgetsBinding.instance.addPostFrameCallback((_) => _leaveWhenDone());
  }

  void _leaveWhenDone() {
    if (!mounted || ref.read(batchProvider).report == null) return;
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.pushReplacementNamed(context, AppRoutes.report);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(batchProvider, (_, _) => _leaveWhenDone());
    final batch = ref.watch(batchProvider);
    final current = batch.current;
    final height = MediaQuery.sizeOf(context).height;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) showNote(context, AppStrings.useStop);
      },
      child: AppPage(
        title: AppStrings.converting,
        isHome: true,
        bottom: [
          SecondaryButton(
            AppStrings.stop,
            onPressed: batch.isStopping
                ? null
                : ref.read(batchProvider.notifier).stop,
          ),
        ],
        children: [
          SizedBox(height: height < 700 ? 8 : 60),
          if (current != null)
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: height * 0.32),
              child: AspectRatio(
                aspectRatio: 1.4,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: PhotoThumb(
                    current.uri,
                    label: current.format?.label ?? '',
                    // The phone keeps pictures of this size. Larger ones mean
                    // decoding the whole photo a second time.
                    pixels: 512,
                    keepsLast: true,
                  ),
                ),
              ),
            ),
          const SizedBox(height: 24),
          FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: Text(
              AppStrings.progress(batch.done, batch.total),
              style: AppTextStyles.display.copyWith(fontSize: 52),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            batch.isStopping
                ? AppStrings.stopping
                : AppStrings.nameTo(
                    current?.name ?? '',
                    batch.settings.format.label,
                  ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body,
          ),
          const SizedBox(height: 14),
          ProgressSegments(done: batch.done, total: batch.total),
          const SizedBox(height: 18),
          Text(
            batch.inBackground ? AppStrings.canLeave : AppStrings.keepOpen,
            style: AppTextStyles.body,
          ),
        ],
      ),
    );
  }
}
