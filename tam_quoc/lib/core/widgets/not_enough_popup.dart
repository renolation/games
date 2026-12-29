import 'package:flutter/widgets.dart';

import '../constants/app_colors.dart';
import '../constants/app_strings.dart';
import '../constants/app_text_styles.dart';
import '../drawing/game_icon.dart';
import '../entities/game_resource.dart';
import '../entities/resource_bag.dart';
import '../utils/formatters.dart';
import 'game_button.dart';
import 'game_popup.dart';
import 'item_tile.dart';

/// Một nơi kiếm thêm tài nguyên đang thiếu.
typedef ResourceSource = ({
  GameIcon icon,
  String name,
  String hint,
  VoidCallback onGo,
});

/// Báo thiếu gì, thiếu bao nhiêu và chỉ chỗ kiếm. Bấm Tới thì cửa sổ tự đóng.
Future<void> showNotEnough(
  BuildContext context, {
  required ResourceBag cost,
  required ResourceBag wallet,
  required List<ResourceSource> sources,
}) {
  final MapEntry(key: resource, value: amount) = wallet
      .missingFor(cost)
      .entries
      .first;
  return showGamePopup<void>(
    context,
    title: AppStrings.notEnough(AppStrings.resource(resource)),
    builder: (context) => _Details(
      resource: resource,
      need: cost[resource],
      have: wallet[resource],
      missing: amount,
      sources: sources,
    ),
  );
}

class _Details extends StatelessWidget {
  const _Details({
    required this.resource,
    required this.need,
    required this.have,
    required this.missing,
    required this.sources,
  });

  final GameResource resource;
  final int need;
  final int have;
  final int missing;
  final List<ResourceSource> sources;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          ItemTile.resource(resource, need, size: 62),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.needAndHave(
                    formatThousands(need),
                    formatThousands(have),
                  ),
                ),
                Text(
                  AppStrings.stillMissing(formatThousands(missing)),
                  style: const TextStyle(color: AppColors.red),
                ),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      Text(AppStrings.whereToGet, style: AppTextStyles.display(20)),
      for (final source in sources)
        Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: AppColors.paperOrnament)),
          ),
          child: Row(
            children: [
              GameIconView(source.icon, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(source.name),
                    Text(
                      source.hint,
                      style: AppTextStyles.body.copyWith(
                        color: AppColors.textMuted,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              GameButton(
                AppStrings.goTo,
                style: GameButtonStyle.teal,
                isSmall: true,
                width: 80,
                onPressed: () {
                  Navigator.pop(context);
                  source.onGo();
                },
              ),
            ],
          ),
        ),
    ],
  );
}
