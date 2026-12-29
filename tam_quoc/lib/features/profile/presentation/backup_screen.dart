import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../profile_di.dart';

/// Chép tiến trình ra ngoài thành một đoạn mã, hoặc lấy lại từ mã đã cất.
class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> {
  Backup? _backup;

  Future<void> _copy() async {
    final code = ref.read(profileControllerProvider).backupCode();
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    setState(() {});
    showGameToast(context, AppStrings.codeCopied);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final backup = ref
        .read(profileControllerProvider)
        .readBackup(data?.text ?? '');
    setState(() => _backup = backup);
    if (backup == null) showGameToast(context, AppStrings.wrongCode);
  }

  void _restore(Backup backup) {
    ref.read(profileControllerProvider).restore(backup);
    showGameToast(context, AppStrings.restored);
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final days = ref.read(profileControllerProvider).daysSinceBackup;
    final backup = _backup;
    final text = AppTextStyles.body.copyWith(fontSize: 18);
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(AppStrings.backup),
      bottom: const BackFooter(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        child: Column(
          children: [
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.backupSave, style: AppTextStyles.display(25)),
                  const SizedBox(height: 6),
                  Text(AppStrings.backupSaveText, style: text),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: Text(AppStrings.lastBackup, style: text)),
                      Text(
                        days == null
                            ? AppStrings.neverBackedUp
                            : AppStrings.daysAgo(days),
                        style: text.copyWith(color: AppColors.red),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: GameButton(
                      AppStrings.copyCode,
                      width: 170,
                      onPressed: () => unawaited(_copy()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(AppStrings.restore, style: AppTextStyles.display(25)),
                  const SizedBox(height: 6),
                  Text(AppStrings.restoreText, style: text),
                  if (backup != null) ...[
                    const SizedBox(height: 12),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: 10,
                        children: [
                          _Side(
                            AppStrings.onDevice,
                            ref.watch(progressSummaryProvider),
                            const Color(0xFFF0D595),
                          ),
                          _Side(
                            AppStrings.inCode,
                            backup.summary,
                            const Color(0xFFE3D3A4),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      AppStrings.restoreWarning,
                      style: text.copyWith(color: AppColors.red),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Center(
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      alignment: WrapAlignment.center,
                      children: [
                        GameButton(
                          AppStrings.pasteCode,
                          style: GameButtonStyle.teal,
                          width: 130,
                          onPressed: () => unawaited(_paste()),
                        ),
                        if (backup != null)
                          GameButton(
                            AppStrings.restoreButton,
                            width: 150,
                            onPressed: () => _restore(backup),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Side extends StatelessWidget {
  const _Side(this.title, this.summary, this.color);

  final String title;
  final ProgressSummary summary;
  final Color color;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color,
        border: Border.all(color: AppColors.ink, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTextStyles.display(20)),
          for (final line in [
            '${AppStrings.lordLevel}: ${summary.level}',
            '${AppStrings.stageRow}: ${summary.stage}',
            AppStrings.heroesOwned(summary.heroes),
          ])
            Text(line, style: AppTextStyles.body.copyWith(fontSize: 18)),
        ],
      ),
    ),
  );
}
