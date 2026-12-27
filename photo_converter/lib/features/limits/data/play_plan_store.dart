import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../domain/entities/plan.dart';
import '../domain/repositories/plan_store.dart';

/// Plans sold through the store of the phone. The products do not exist in
/// Play Console yet, so [plans] is empty until they are created there.
class PlayPlanStore implements PlanStore {
  PlayPlanStore([InAppPurchase? store])
    : _store = store ?? InAppPurchase.instance {
    _store.purchaseStream.listen(_onPurchases);
  }

  static const productIds = {
    PlanKind.lifetime: 'unlimited_lifetime',
    PlanKind.yearly: 'unlimited_yearly',
    PlanKind.monthly: 'unlimited_monthly',
  };
  static const _answerLimit = Duration(seconds: 15);

  final InAppPurchase _store;
  final _products = <PlanKind, ProductDetails>{};
  final _activations = StreamController<PlanKind>.broadcast();
  Completer<PurchaseOutcome>? _buying;
  Completer<Set<PlanKind>?>? _asking;

  @override
  Stream<PlanKind> get activations => _activations.stream;

  @override
  Future<List<Plan>> plans() async {
    try {
      if (!await _store.isAvailable()) return const [];
      final answer = await _store.queryProductDetails(
        productIds.values.toSet(),
      );
      for (final kind in PlanKind.values) {
        final matches = [
          for (final p in answer.productDetails)
            if (p.id == productIds[kind]) p,
        ];
        // A subscription comes once per offer, all at the same first price.
        if (matches.isNotEmpty) _products[kind] = matches.first;
      }
      return [
        for (final MapEntry(key: kind, value: p) in _products.entries)
          Plan(kind: kind, price: p.price, rawPrice: p.rawPrice),
      ];
    } on PlatformException {
      return const [];
    }
  }

  @override
  Future<PurchaseOutcome> buy(PlanKind kind) async {
    final product = _products[kind];
    if (product == null || _buying != null) return PurchaseOutcome.failed;
    final buying = _buying = Completer<PurchaseOutcome>();
    try {
      final opened = await _store.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
      return opened ? await buying.future : PurchaseOutcome.failed;
    } on PlatformException {
      return PurchaseOutcome.failed;
    } finally {
      _buying = null;
    }
  }

  @override
  Future<Set<PlanKind>?> owned() async {
    final running = _asking;
    if (running != null) return running.future;
    final asking = _asking = Completer<Set<PlanKind>?>();
    try {
      if (!await _store.isAvailable()) return null;
      // On Android the answer is always sent, also when nothing is owned.
      await _store.restorePurchases();
      return await asking.future.timeout(_answerLimit, onTimeout: () => null);
    } on Exception {
      return null;
    } finally {
      _asking = null;
      if (!asking.isCompleted) asking.complete(null);
    }
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    final restored = purchases.every(
      (p) => p.status == PurchaseStatus.restored,
    );
    final active = <PlanKind>{};
    for (final p in purchases) {
      final kind = _kindOf(p.productID);
      final paid =
          p.status == PurchaseStatus.purchased ||
          p.status == PurchaseStatus.restored;
      if (kind != null && paid && !_isUnpaid(p)) {
        active.add(kind);
        // Google gives the money back after three days without this.
        if (p.pendingCompletePurchase) await _store.completePurchase(p);
      }
    }
    if (restored) {
      final asking = _asking;
      if (asking != null && !asking.isCompleted) asking.complete(active);
      return;
    }
    active.forEach(_activations.add);
    final buying = _buying;
    if (buying == null || buying.isCompleted) return;
    buying.complete(
      active.isNotEmpty
          ? PurchaseOutcome.bought
          : purchases.any((p) => p.status == PurchaseStatus.pending)
          ? PurchaseOutcome.pending
          : purchases.any((p) => p.status == PurchaseStatus.canceled)
          ? PurchaseOutcome.cancelled
          : PurchaseOutcome.failed,
    );
  }

  static PlanKind? _kindOf(String productId) {
    for (final e in productIds.entries) {
      if (e.value == productId) return e.key;
    }
    return null;
  }

  /// The plugin marks every past purchase as restored, also one still waiting
  /// for a cash payment. Play writes 4 in the receipt for those.
  static bool _isUnpaid(PurchaseDetails p) {
    try {
      final receipt = jsonDecode(p.verificationData.localVerificationData);
      return receipt is Map && receipt['purchaseState'] == 4;
    } on FormatException {
      return false;
    }
  }
}
