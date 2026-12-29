import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tam_quoc/core/core_di.dart';
import 'package:tam_quoc/features/campaign/campaign_di.dart';
import 'package:tam_quoc/features/campaign/domain/entities/stage.dart';

/// Coi như đã qua [cleared] ải Thường.
void clearStages(ProviderContainer game, int cleared) => game
    .read(gameSaveProvider.notifier)
    .commit(
      (draft) => draft.update(
        campaignSlice,
        (progress) => progress.copyWith(
          cleared: {Difficulty.normal: cleared},
          idleSince: game.read(clockProvider)(),
        ),
      ),
    );
