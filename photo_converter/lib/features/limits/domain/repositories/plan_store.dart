import '../entities/plan.dart';

enum PurchaseOutcome { bought, pending, cancelled, failed }

abstract interface class PlanStore {
  /// Plans that can be bought now. Empty when the store cannot be reached.
  Future<List<Plan>> plans();

  Future<PurchaseOutcome> buy(PlanKind kind);

  /// Plans the store account owns now, or null when the store cannot tell.
  Future<Set<PlanKind>?> owned();

  /// Plans that became active outside [buy], such as a delayed payment.
  Stream<PlanKind> get activations;
}

abstract interface class PlanCache {
  PlanKind? read();
  Future<void> write(PlanKind? plan);
}
