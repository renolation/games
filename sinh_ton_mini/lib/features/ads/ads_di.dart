import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import 'data/repositories/stored_ad_history_repository.dart';
import 'data/services/google_ad_service.dart';
import 'data/widgets/google_banner_ad.dart';
import 'domain/ad_coordinator.dart';
import 'domain/entities/ad_status.dart';
import 'domain/services/ad_service.dart';

final adServiceProvider = Provider<AdService>((ref) {
  final service = GoogleAdService();
  ref.onDispose(service.dispose);
  return service;
});

/// Widget banner của SDK, tách ra để test không phải dựng view native.
final bannerAdProvider = Provider<Widget>((ref) => const GoogleBannerAd());

final adCoordinatorProvider = Provider<AdCoordinator>(
  (ref) => AdCoordinator(
    service: ref.watch(adServiceProvider),
    history: StoredAdHistoryRepository(ref.watch(keyValueStoreProvider)),
    now: ref.watch(clockProvider),
  ),
);

final adStatusProvider = NotifierProvider<AdStatusNotifier, AdStatus>(
  AdStatusNotifier.new,
);

class AdStatusNotifier extends Notifier<AdStatus> {
  @override
  AdStatus build() {
    final service = ref.watch(adServiceProvider);
    final subscription = service.changes.listen((next) => state = next);
    ref.onDispose(subscription.cancel);
    return service.status;
  }
}
