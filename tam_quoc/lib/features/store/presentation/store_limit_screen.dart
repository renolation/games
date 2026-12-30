import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/constants/store_strings.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../store_controller.dart';
import '../store_di.dart';

/// Giới Hạn Chi Tiêu: mức mỗi tháng và năm sinh.
class StoreLimitScreen extends ConsumerStatefulWidget {
  const StoreLimitScreen({super.key});

  @override
  ConsumerState<StoreLimitScreen> createState() => _StoreLimitScreenState();
}

class _StoreLimitScreenState extends ConsumerState<StoreLimitScreen> {
  late final int _thisYear = ref.read(storeRightsProvider).now.year;

  /// Chưa khai thì bắt đầu ở tuổi nhỏ: bấm Lưu mà không chỉnh gì cũng không mở
  /// mức cao.
  late int _year = ref.read(storeBookProvider).birthYear ?? _thisYear - 17;
  late int? _limit = ref.read(storeBookProvider).monthlyLimit;

  static const _oldest = 100;

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(storeCatalogProvider);
    final isMinor = _thisYear - _year < catalog.adultAge;
    final lowest = catalog.limits.first;
    final selected = isMinor ? lowest : _limit;
    final options = <int?>[...catalog.limits, null];
    void year(int step) => setState(
      () => _year = (_year + step).clamp(_thisYear - _oldest, _thisYear - 3),
    );
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(StoreStrings.limits),
      bottom: const BackFooter(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: PaperPanel(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text(
                StoreStrings.limitsText,
                style: AppTextStyles.body.copyWith(fontSize: 18),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in options)
                    _Option(
                      option == null
                          ? StoreStrings.noLimit
                          : StoreStrings.price(option),
                      isSelected: option == selected,
                      onTap: isMinor && option != lowest
                          ? null
                          : () => setState(() => _limit = option),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              Text(StoreStrings.birthYear, style: AppTextStyles.display(20)),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _Step(
                    '−',
                    StoreStrings.olderYear,
                    () => year(-1),
                    () => year(-10),
                  ),
                  SizedBox(
                    width: 110,
                    child: Text(
                      '$_year',
                      textAlign: TextAlign.center,
                      style: AppTextStyles.display(30),
                    ),
                  ),
                  _Step(
                    '+',
                    StoreStrings.newerYear,
                    () => year(1),
                    () => year(10),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              const Text(
                StoreStrings.yearHint,
                style: TextStyle(color: AppColors.textMuted),
              ),
              const SizedBox(height: 10),
              Text(
                isMinor
                    ? StoreStrings.minorNote(StoreStrings.price(lowest))
                    : StoreStrings.adultNote,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  fontSize: 18,
                  color: isMinor ? AppColors.red : AppColors.ink,
                ),
              ),
              const SizedBox(height: 16),
              GameButton(
                StoreStrings.save,
                width: 160,
                onPressed: () {
                  ref
                      .read(storeControllerProvider)
                      .saveLimits(monthlyLimit: selected, birthYear: _year);
                  showGameToast(context, StoreStrings.saved);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  const _Option(this.label, {required this.isSelected, required this.onTap});

  final String label;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GameTap(
    onTap: onTap,
    selected: isSelected,
    label: label,
    child: Opacity(
      opacity: onTap == null ? .5 : 1,
      child: Container(
        width: 154,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: AppColors.ink, width: 2),
          color: isSelected ? const Color(0xFFD9B565) : AppColors.paperDark,
        ),
        child: Text(label, style: AppTextStyles.display(18)),
      ),
    ),
  );
}

/// Chạm để đổi một năm, giữ để đổi mười năm.
class _Step extends StatelessWidget {
  const _Step(this.sign, this.label, this.onTap, this.onHold);

  final String sign;
  final String label;
  final VoidCallback onTap;
  final VoidCallback onHold;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onLongPress: onHold,
    child: GameTap(
      onTap: onTap,
      label: label,
      child: Container(
        width: 52,
        height: 52,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.teal,
          border: Border.all(color: AppColors.ink, width: 2),
        ),
        child: Text(
          sign,
          style: AppTextStyles.display(28, color: AppColors.textOnDark),
        ),
      ),
    ),
  );
}
