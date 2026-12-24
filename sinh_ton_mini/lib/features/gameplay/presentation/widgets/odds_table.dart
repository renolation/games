import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_strings.dart';
import '../../domain/entities/tier.dart';
import '../../domain/tier_odds.dart';

/// Bảng tỉ lệ bốn bậc theo cấp hoặc theo đợt.
class OddsTable extends StatelessWidget {
  const OddsTable({
    required this.column,
    required this.rows,
    this.last,
    super.key,
  });

  /// "Cấp" hoặc "Đợt".
  final String column;
  final List<TierOdds> rows;

  /// Giá trị cuối của dòng cuối, hoặc null khi không có giới hạn trên.
  final int? last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Table(
        columnWidths: const {0: FlexColumnWidth(2)},
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            children: [
              _cell(column, AppColors.textMuted, start: true),
              for (final tier in Tier.values)
                _cell(AppStrings.tier(tier.index), AppColors.tiers[tier.index]),
            ],
          ),
          for (final (i, row) in rows.indexed)
            TableRow(
              children: [
                _cell(
                  AppStrings.range(
                    row.from,
                    i + 1 < rows.length ? rows[i + 1].from - 1 : last,
                  ),
                  AppColors.text,
                  start: true,
                ),
                for (final percent in row.percents)
                  _cell(
                    '$percent%',
                    percent == 0 ? AppColors.textDim : AppColors.text,
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _cell(String text, Color color, {bool start = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: start ? Alignment.centerLeft : Alignment.center,
      child: Text(text, style: TextStyle(color: color, fontSize: 14)),
    ),
  );
}
