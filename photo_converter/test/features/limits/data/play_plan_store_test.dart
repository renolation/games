import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:photo_converter/features/limits/data/play_plan_store.dart';
import 'package:photo_converter/features/limits/domain/entities/plan.dart';
import 'package:photo_converter/features/limits/domain/repositories/plan_store.dart';

class _Store implements InAppPurchase {
  final updates = StreamController<List<PurchaseDetails>>();
  final completed = <String>[];
  bool available = true;
  List<PurchaseDetails> past = [];

  @override
  Stream<List<PurchaseDetails>> get purchaseStream => updates.stream;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<ProductDetailsResponse> queryProductDetails(Set<String> ids) async =>
      ProductDetailsResponse(
        productDetails: [
          for (final id in ids)
            ProductDetails(
              id: id,
              title: id,
              description: id,
              price: r'$1',
              rawPrice: 1,
              currencyCode: 'USD',
            ),
        ],
        notFoundIDs: [],
      );

  @override
  Future<bool> buyNonConsumable({required PurchaseParam purchaseParam}) async =>
      true;

  @override
  Future<void> completePurchase(PurchaseDetails purchase) async =>
      completed.add(purchase.productID);

  @override
  Future<void> restorePurchases({String? applicationUserName}) async =>
      updates.add(past);

  @override
  Object? noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

PurchaseDetails _purchase(
  String id,
  PurchaseStatus status, {
  String receipt = '{"purchaseState":0}',
}) => PurchaseDetails(
  productID: id,
  verificationData: PurchaseVerificationData(
    localVerificationData: receipt,
    serverVerificationData: '',
    source: 'google_play',
  ),
  transactionDate: null,
  status: status,
)..pendingCompletePurchase = true;

void main() {
  late _Store store;
  late PlayPlanStore plans;

  setUp(() {
    store = _Store();
    plans = PlayPlanStore(store);
  });

  Future<PurchaseOutcome> buyWith(List<PurchaseDetails> answer) async {
    await plans.plans();
    final outcome = plans.buy(PlanKind.lifetime);
    await pumpEventQueue();
    store.updates.add(answer);
    return outcome;
  }

  test('confirms a paid plan, so that the store keeps it', () async {
    expect(
      await buyWith([
        _purchase('unlimited_lifetime', PurchaseStatus.purchased),
      ]),
      PurchaseOutcome.bought,
    );
    expect(store.completed, ['unlimited_lifetime']);
  });

  test('a waiting payment starts the plan only once it is paid', () async {
    expect(
      await buyWith([_purchase('unlimited_lifetime', PurchaseStatus.pending)]),
      PurchaseOutcome.pending,
    );
    expect(store.completed, isEmpty);
    final started = plans.activations.first;
    store.updates.add([
      _purchase('unlimited_lifetime', PurchaseStatus.purchased),
    ]);
    expect(await started, PlanKind.lifetime);
  });

  test('tells cancelled from failed', () async {
    expect(
      await buyWith([_purchase('', PurchaseStatus.canceled)]),
      PurchaseOutcome.cancelled,
    );
    expect(
      await buyWith([_purchase('', PurchaseStatus.error)]),
      PurchaseOutcome.failed,
    );
  });

  test('finds what is owned, and that nothing is owned', () async {
    store.past = [_purchase('unlimited_yearly', PurchaseStatus.restored)];
    expect(await plans.owned(), {PlanKind.yearly});
    store.past = [];
    expect(await plans.owned(), isEmpty);
  });

  test('a restored purchase that is not paid yet does not count', () async {
    store.past = [
      _purchase(
        'unlimited_lifetime',
        PurchaseStatus.restored,
        receipt: '{"purchaseState":4}',
      ),
    ];
    expect(await plans.owned(), isEmpty);
    expect(store.completed, isEmpty);
  });

  test('says nothing about plans when the store is out of reach', () async {
    store.available = false;
    expect(await plans.owned(), isNull);
    expect(await plans.plans(), isEmpty);
  });
}
