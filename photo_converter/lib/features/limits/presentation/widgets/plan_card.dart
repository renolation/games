import 'package:material_ui/material_ui.dart';

import '../../../../core/app_colors.dart';
import '../../../../core/app_strings.dart';
import '../../../../core/app_text_styles.dart';
import '../../../../core/widgets/app_rows.dart';
import '../../domain/entities/plan.dart';

class PlanCard extends StatelessWidget {
  const PlanCard({
    super.key,
    required this.plan,
    required this.selected,
    this.onTap,
  });

  final Plan plan;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final perMonth = plan.pricePerMonth;
    final detail = switch (plan.kind) {
      PlanKind.lifetime => AppStrings.planLifetimeDetail,
      PlanKind.yearly =>
        perMonth == null
            ? AppStrings.planYearlyDetailShort
            : AppStrings.planYearlyDetail(perMonth),
      PlanKind.monthly => AppStrings.planMonthlyDetail,
    };
    return MergeSemantics(
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        child: Material(
          color: AppColors.background,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: selected ? AppColors.text : AppColors.line,
              width: selected ? 2 : 1.5,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                spacing: 14,
                children: [
                  RadioMark(selected: selected),
                  Expanded(
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppStrings.planNames[plan.kind.name]!,
                              style: AppTextStyles.row,
                            ),
                            Text(detail, style: AppTextStyles.detail),
                          ],
                        ),
                        Text(plan.price, style: AppTextStyles.button),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
