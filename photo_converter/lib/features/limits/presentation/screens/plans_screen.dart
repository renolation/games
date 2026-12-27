import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/app_strings.dart';
import '../../../../core/app_text_styles.dart';
import '../../../../core/widgets/app_buttons.dart';
import '../../../../core/widgets/app_page.dart';
import '../../../../core/widgets/headline.dart';
import '../../domain/entities/plan.dart';
import '../../domain/repositories/plan_store.dart';
import '../../limits_di.dart';
import '../widgets/plan_card.dart';

class PlansScreen extends ConsumerStatefulWidget {
  const PlansScreen({super.key});

  @override
  ConsumerState<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends ConsumerState<PlansScreen> {
  PlanKind _kind = PlanKind.lifetime;
  bool _busy = false;

  Future<void> _run(Future<String?> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    final note = await action();
    if (!mounted) return;
    setState(() => _busy = false);
    if (note != null) showNote(context, note);
  }

  Future<void> _buy(Plan plan) => _run(
    () async => switch (await ref.read(planProvider.notifier).buy(plan.kind)) {
      PurchaseOutcome.bought || PurchaseOutcome.cancelled => null,
      PurchaseOutcome.pending => AppStrings.purchasePending,
      PurchaseOutcome.failed => AppStrings.purchaseFailed,
    },
  );

  Future<void> _restore() => _run(() async {
    if (!await ref.read(planProvider.notifier).refresh()) {
      return AppStrings.restoreFailed;
    }
    return ref.read(planProvider) == null ? AppStrings.restoreNothing : null;
  });

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(planProvider);
    final answer = ref.watch(plansProvider);
    final plans = answer.value ?? const <Plan>[];
    final chosen =
        plans.where((p) => p.kind == _kind).firstOrNull ?? plans.firstOrNull;
    if (active != null) return _ActivePlan(active);
    return AppPage(
      bottom: [
        if (chosen != null)
          PrimaryButton(switch (chosen.kind) {
            PlanKind.lifetime => AppStrings.buy(chosen.price),
            PlanKind.yearly => AppStrings.subscribeYearly(chosen.price),
            PlanKind.monthly => AppStrings.subscribeMonthly(chosen.price),
          }, onPressed: _busy ? null : () => _buy(chosen))
        else if (!answer.isLoading)
          PrimaryButton(
            AppStrings.tryAgain,
            onPressed: () => ref.invalidate(plansProvider),
          ),
        LinkButton(AppStrings.restore, onPressed: _busy ? null : _restore),
      ],
      children: [
        const SizedBox(height: 4),
        const Headline(AppStrings.goUnlimited),
        const SizedBox(height: 12),
        const Text(AppStrings.plansIntroduction, style: AppTextStyles.body),
        const SizedBox(height: 20),
        if (answer.isLoading)
          const Center(child: CircularProgressIndicator())
        else if (chosen == null)
          const Text(AppStrings.plansUnavailable, style: AppTextStyles.body)
        else ...[
          for (final kind in PlanKind.values)
            for (final plan in plans.where((p) => p.kind == kind))
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: PlanCard(
                  plan: plan,
                  selected: plan == chosen,
                  onTap: _busy ? null : () => setState(() => _kind = kind),
                ),
              ),
          const SizedBox(height: 8),
          Text(switch (chosen.kind) {
            PlanKind.lifetime => AppStrings.lifetimeTerms(chosen.price),
            PlanKind.yearly => AppStrings.yearlyTerms(chosen.price),
            PlanKind.monthly => AppStrings.monthlyTerms(chosen.price),
          }, style: AppTextStyles.detail),
        ],
      ],
    );
  }
}

class _ActivePlan extends StatelessWidget {
  const _ActivePlan(this.kind);

  final PlanKind kind;

  @override
  Widget build(BuildContext context) => AppPage(
    children: [
      const SizedBox(height: 4),
      const Headline(AppStrings.planActive),
      const SizedBox(height: 12),
      Text(
        '${AppStrings.planNames[kind.name]}. ${AppStrings.planActiveDetail}',
        style: AppTextStyles.body,
      ),
      if (kind == PlanKind.lifetime) ...[
        const SizedBox(height: 12),
        const Text(
          AppStrings.lifetimeWithSubscription,
          style: AppTextStyles.body,
        ),
      ],
    ],
  );
}
