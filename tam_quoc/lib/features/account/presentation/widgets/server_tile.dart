import 'package:flutter/widgets.dart';

import '../../../../core/constants/account_strings.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/game_tap.dart';
import '../../domain/entities/game_server.dart';
import '../account_labels.dart';

class StatusDot extends StatelessWidget {
  const StatusDot(this.status, {super.key});

  final ServerStatus status;

  @override
  Widget build(BuildContext context) => Container(
    width: 12,
    height: 12,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: statusColor(status),
    ),
  );
}

/// Một server trong danh sách, kèm nhân vật nếu có.
class ServerTile extends StatelessWidget {
  const ServerTile(
    this.entry, {
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final ServerEntry entry;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (:server, :character) = entry;
    final muted = AppTextStyles.body.copyWith(color: AppColors.textMuted);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: GameTap(
        onTap: onTap,
        selected: isSelected,
        child: Opacity(
          opacity: server.isDown ? 0.6 : 1,
          child: Container(
            constraints: const BoxConstraints(minHeight: 66),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFE3D6B4),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: isSelected ? AppColors.alert : AppColors.paperOrnament,
                width: 3,
              ),
            ),
            child: Row(
              children: [
                StatusDot(server.status),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        server.label,
                        style: AppTextStyles.body.copyWith(fontSize: 20),
                      ),
                      if (character != null)
                        Text(
                          AccountStrings.character(
                            character.name,
                            character.level,
                            stageText(character.stage),
                          ),
                          style: muted.copyWith(fontSize: 15),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(statusText(server), style: muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
