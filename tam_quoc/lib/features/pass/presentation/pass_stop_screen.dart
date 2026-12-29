import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_row.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../domain/entities/pass_effect.dart';
import '../domain/entities/pass_node.dart';
import '../domain/entities/pass_run.dart';
import '../pass_di.dart';
import 'pass_labels.dart';
import 'widgets/revive_popup.dart';

/// Kỳ Ngộ hoặc Thương Nhân. Rời đi mà chưa chọn thì chặng vẫn còn đó.
class PassStopScreen extends ConsumerStatefulWidget {
  const PassStopScreen(this.index, {super.key});

  final int index;

  @override
  ConsumerState<PassStopScreen> createState() => _PassStopScreenState();
}

class _PassStopScreenState extends ConsumerState<PassStopScreen> {
  /// Giữ nguyên chặng đang xem: sau khi chọn thì chuyến đã sang tầng khác.
  late final PassRun _run = ref.read(passRunProvider)!;
  late final PassEvent _event = ref.read(passEventProvider(widget.index));
  late final bool _isMerchant =
      ref.read(passMapProvider)[_run.path.length][widget.index].kind ==
      NodeKind.merchant;

  void _choose(PassEffect effect) {
    if (!ref.read(passControllerProvider).choose(widget.index, effect)) {
      return showGameToast(context, AppStrings.passNoMerit);
    }
    if (effect.buff == null) return Navigator.pop(context);
    unawaited(Navigator.pushReplacementNamed(context, AppRoutes.passBuff));
  }

  Future<void> _buy(int good, PassEffect effect) async {
    String? reviveId;
    if (effect.revive > 0) {
      if (ref.read(passRunProvider)!.fallen.isEmpty) {
        return showGameToast(context, AppStrings.passNobodyFallen);
      }
      reviveId = await chooseFallen(context, ref, percent: effect.revive);
      if (reviveId == null || !mounted) return;
    }
    final isBought = ref
        .read(passControllerProvider)
        .buyGood(widget.index, good, reviveId: reviveId);
    if (!isBought) return showGameToast(context, AppStrings.passNoMerit);
    if (effect.buff != null) {
      unawaited(Navigator.pushNamed(context, AppRoutes.passBuff));
    }
  }

  @override
  Widget build(BuildContext context) {
    final heroes = ref.watch(heroesProvider);
    final host = heroes[_isMerchant ? 'lo_tuc' : _event.heroId]!;
    return GameScaffold(
      background: GameBackground.bamboo,
      shade: const BoxDecoration(color: Color(0x59101C1C)),
      header: ScreenTitleBar(
        AppStrings.passNode(_isMerchant ? NodeKind.merchant : NodeKind.event),
        trailing: const [
          MoneyChips([GameResource.merit]),
        ],
      ),
      bottom: const BackFooter(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
        child: Column(
          children: [
            Expanded(child: HeroFigure(host.id, host.role)),
            const SizedBox(height: 8),
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: _isMerchant ? _goods() : _options(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _options() => [
    Text(_event.title, style: AppTextStyles.display(23)),
    const SizedBox(height: 4),
    Text(_event.text),
    for (final (index, option) in _event.options.indexed) ...[
      const SizedBox(height: 12),
      GameButton(
        option.name,
        subtitle: effectText(option.effect),
        style: index == 0 ? GameButtonStyle.red : GameButtonStyle.teal,
        onPressed: () => _choose(option.effect),
      ),
    ],
  ];

  List<Widget> _goods() {
    final goods = ref.watch(passRulesProvider).merchant;
    final bought = ref.watch(passRunProvider)?.bought ?? const <int>{};
    return [
      const Text(AppStrings.passMerchantText),
      for (final (index, good) in goods.indexed)
        PaperRow(
          child: Row(
            children: [
              Expanded(child: Text(effectText(good.effect))),
              if (bought.contains(index))
                Text(
                  AppStrings.sold,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textMuted,
                  ),
                )
              else ...[
                const GameIconView(GameIcon.fan, size: 24),
                const SizedBox(width: 6),
                GameButton(
                  '${good.price}',
                  isSmall: true,
                  width: 80,
                  onPressed: () => unawaited(_buy(index, good.effect)),
                ),
              ],
            ],
          ),
        ),
      const SizedBox(height: 12),
      GameButton(
        AppStrings.passLeaveMerchant,
        style: GameButtonStyle.teal,
        onPressed: () {
          ref.read(passControllerProvider).leave(widget.index);
          Navigator.pop(context);
        },
      ),
    ];
  }
}
