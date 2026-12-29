import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/entities/game_resource.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/coach_target.dart';
import '../../../core/widgets/day_countdown.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_popup.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/game_toast.dart';
import '../../../core/widgets/health_bar.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/money_chips.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../battle/battle_di.dart';
import '../../battle/domain/entities/lineup.dart';
import '../domain/entities/pass_node.dart';
import '../domain/entities/pass_rules.dart';
import '../domain/entities/pass_run.dart';
import '../pass_di.dart';
import 'widgets/pass_map_view.dart';
import 'widgets/revive_popup.dart';

/// Bản đồ Vượt Quan: chọn chặng kế tiếp, xem máu của đội.
class PassScreen extends ConsumerStatefulWidget {
  const PassScreen({super.key});

  @override
  ConsumerState<PassScreen> createState() => _PassScreenState();
}

class _PassScreenState extends ConsumerState<PassScreen> {
  /// Chặng đang xem, kèm số chặng đã qua lúc chọn để không dùng nhầm sang tầng
  /// sau.
  (int, int)? _picked;

  Future<void> _abandon() async {
    final isSure = await showGamePopup<bool>(
      context,
      title: AppStrings.passAbandon,
      builder: (_) =>
          const Text(AppStrings.passAbandonAsk, textAlign: TextAlign.center),
      actions: (context) => [
        GameButton(
          AppStrings.passKeep,
          style: GameButtonStyle.teal,
          width: 130,
          onPressed: () => Navigator.pop(context),
        ),
        GameButton(
          AppStrings.passAbandon,
          width: 130,
          onPressed: () => Navigator.pop(context, true),
        ),
      ],
    );
    if (isSure != true || !mounted) return;
    ref.read(passControllerProvider).abandon();
    unawaited(Navigator.pushNamed(context, AppRoutes.passEnd));
  }

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(passRunProvider);
    final rules = ref.watch(passRulesProvider);
    final choices = ref.watch(passChoicesProvider);
    final selected = switch (_picked) {
      (final steps, final index)
          when steps == run?.steps && choices.contains(index) =>
        index,
      _ => choices.length == 1 ? choices.first : null,
    };
    return GameScaffold(
      background: GameBackground.mountain,
      shade: const BoxDecoration(color: Color(0x8C101C1C)),
      header: ScreenTitleBar(
        run == null
            ? AppStrings.pass
            : AppStrings.passTitle(run.pass + 1, rules.stages[run.pass].name),
        trailing: const [
          MoneyChips([GameResource.merit]),
        ],
      ),
      bottom: BackFooter(
        actions: [
          if (run != null && !run.isOver)
            GameButton(
              AppStrings.passAbandon,
              style: GameButtonStyle.teal,
              width: 130,
              onPressed: () => unawaited(_abandon()),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
        child: Column(
          children: [
            Expanded(
              child: PassMapView(
                layers: ref.watch(passMapProvider),
                path: run?.path ?? const [],
                choices: run == null || run.offer.isNotEmpty
                    ? const {}
                    : choices,
                selected: selected,
                onSelected: (index) =>
                    setState(() => _picked = (run!.steps, index)),
              ),
            ),
            const SizedBox(height: 8),
            if (run != null && !run.isOver) ...[
              _TeamStrip(run),
              const SizedBox(height: 8),
            ],
            PaperPanel(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              // Cao đều nhau để bản đồ không nhảy khi chọn chặng.
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 110),
                child: Center(
                  heightFactor: 1,
                  child: switch (run) {
                    null => const _StartPanel(),
                    PassRun(isOver: true) => const _OverPanel(),
                    PassRun(:final offer) when offer.isNotEmpty =>
                      const _BuffPanel(),
                    _ when selected == null => const Text(AppStrings.passPick),
                    _ => _NodePanel(selected),
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StartPanel extends ConsumerWidget {
  const _StartPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    children: [
      const Text(AppStrings.passRulesText),
      const SizedBox(height: 10),
      CoachTarget(
        'pass.start',
        child: GameButton(
          AppStrings.passStart,
          width: 170,
          onPressed: ref.read(passControllerProvider).start,
        ),
      ),
    ],
  );
}

class _OverPanel extends ConsumerWidget {
  const _OverPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    children: [
      Text(AppStrings.passFinished, style: AppTextStyles.display(22)),
      DayCountdown(
        until: ref.watch(nextPassDayProvider),
        builder: (left) => Text(AppStrings.passNext(left)),
      ),
      const SizedBox(height: 10),
      GameButton(
        AppStrings.passSeeEnd,
        width: 170,
        onPressed: () =>
            unawaited(Navigator.pushNamed(context, AppRoutes.passEnd)),
      ),
    ],
  );
}

class _BuffPanel extends StatelessWidget {
  const _BuffPanel();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(child: Text(AppStrings.passBuffWaiting)),
      GameButton(
        AppStrings.passChooseBuff,
        width: 160,
        onPressed: () =>
            unawaited(Navigator.pushNamed(context, AppRoutes.passBuff)),
      ),
    ],
  );
}

class _TeamStrip extends ConsumerWidget {
  const _TeamStrip(this.run);

  final PassRun run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final troops = {
      for (final hero in ref.watch(passTroopsProvider)) hero.id: hero,
    };
    final ids = ref.watch(lineupsProvider).of(LineupKind.pass).slots.values;
    return PaperPanel(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
      child: Row(
        children: [
          for (final id in ids)
            if (troops[id] case final hero?)
              Expanded(
                child: Column(
                  children: [
                    Opacity(
                      opacity: run.hasFallen(id) ? 0.4 : 1,
                      child: HeroFace(
                        id,
                        hero.profile.role,
                        hero.profile.faction,
                        size: 44,
                      ),
                    ),
                    const SizedBox(height: 4),
                    if (run.hasFallen(id))
                      const SizedBox(
                        height: 14,
                        child: FittedBox(child: Text(AppStrings.passResting)),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 3,
                        ),
                        child: HealthBar(run.healthOf(id)),
                      ),
                  ],
                ),
              ),
          const SizedBox(width: 6),
          CoachTarget(
            'pass.team',
            child: GameButton(
              AppStrings.passChangeTeam,
              style: GameButtonStyle.teal,
              isSmall: true,
              width: 84,
              onPressed: () => unawaited(
                Navigator.pushNamed(
                  context,
                  AppRoutes.formation,
                  arguments: LineupKind.pass,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NodePanel extends ConsumerWidget {
  const _NodePanel(this.index);

  final int index;

  void _fight(BuildContext context, WidgetRef ref) {
    final mission = ref.read(passControllerProvider).mission(index);
    if (mission == null) {
      return showGameToast(context, AppStrings.passNoTeam);
    }
    unawaited(
      Navigator.pushNamed(context, AppRoutes.battle, arguments: mission),
    );
  }

  Future<void> _revive(BuildContext context, WidgetRef ref) async {
    if (ref.read(passRunProvider)!.fallen.isEmpty) {
      return showGameToast(context, AppStrings.passNobodyFallen);
    }
    final id = await chooseFallen(
      context,
      ref,
      percent: ref.read(passRulesProvider).restRevive,
    );
    if (id != null) ref.read(passControllerProvider).rest(index, reviveId: id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(passRunProvider)!;
    final rules = ref.watch(passRulesProvider);
    final node = ref.watch(passMapProvider)[run.path.length][index];
    final foe = ref.watch(passFoeProvider(index));
    final controller = ref.read(passControllerProvider);
    final kind = AppStrings.passNode(node.kind);
    final buttons = switch (node.kind) {
      NodeKind.battle || NodeKind.elite || NodeKind.boss => [
        CoachTarget(
          'pass.go',
          child: GameButton(
            AppStrings.passFight,
            width: _button,
            onPressed: () => _fight(context, ref),
          ),
        ),
        if (node.kind == NodeKind.battle && run.skips > 0)
          GameButton(
            AppStrings.passSkip,
            style: GameButtonStyle.teal,
            width: _button,
            onPressed: () => controller.skipBattle(index),
          ),
      ],
      NodeKind.rest => [
        GameButton(
          AppStrings.passHeal(rules.restHeal),
          width: _button,
          onPressed: () => controller.rest(index),
        ),
        GameButton(
          AppStrings.passRevive,
          style: GameButtonStyle.teal,
          width: _button,
          onPressed: () => unawaited(_revive(context, ref)),
        ),
      ],
      NodeKind.event || NodeKind.merchant => [
        GameButton(
          AppStrings.passLook,
          width: _button,
          onPressed: () => unawaited(
            Navigator.pushNamed(context, AppRoutes.passStop, arguments: index),
          ),
        ),
      ],
    };
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  foe == null ? kind : '$kind: ${foe.side.name}',
                  style: AppTextStyles.display(22),
                ),
              ),
              Text(AppStrings.passNodeText(node.kind)),
              _BuffLine(rules, run),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (at, button) in buttons.indexed) ...[
              if (at > 0) const SizedBox(height: 8),
              button,
            ],
          ],
        ),
      ],
    );
  }

  static const _button = 118.0;
}

/// Tên các bùa đang có; chạm để xem tác dụng.
class _BuffLine extends StatelessWidget {
  const _BuffLine(this.rules, this.run);

  final PassRules rules;
  final PassRun run;

  @override
  Widget build(BuildContext context) {
    final buffs = [
      for (final MapEntry(key: id, value: level) in run.buffs.entries)
        if (rules.buffs[id] case final buff?) (buff, level),
    ];
    final names = [
      for (final (buff, level) in buffs)
        AppStrings.passBuffLevel(buff.name, level),
    ].join(', ');
    return GameTap(
      onTap: buffs.isEmpty
          ? null
          : () => unawaited(
              showGamePopup<void>(
                context,
                title: AppStrings.passBuffsTitle,
                builder: (_) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (buff, level) in buffs) ...[
                      Text(
                        AppStrings.passBuffLevel(buff.name, level),
                        style: AppTextStyles.display(19),
                      ),
                      Text(buff.textAt(level)),
                      const SizedBox(height: 8),
                    ],
                  ],
                ),
              ),
            ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 30),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            '${AppStrings.passBuffs}'
            '${names.isEmpty ? AppStrings.passNoBuffs : names}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.body.copyWith(color: AppColors.textMuted),
          ),
        ),
      ),
    );
  }
}
