import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/core_di.dart';
import '../../core/utils/uuid.dart';
import '../campaign/campaign_di.dart';
import 'data/fake_store.dart';
import 'data/store_codecs.dart' as codecs;
import 'domain/entities/store_book.dart';
import 'domain/entities/store_catalog.dart';
import 'domain/entities/store_mode.dart';
import 'domain/services/store_gateway.dart';
import 'domain/services/store_rights.dart';

const storeSlice = codecs.storeSlice;

/// Bật mua thử khi dựng: `--dart-define=TEST_STORE=true`.
final storeModeProvider = Provider<StoreMode>(
  (ref) => storeModeFor(
    testFlag: const bool.fromEnvironment('TEST_STORE'),
    isRelease: kReleaseMode,
  ),
);

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final storeCatalogProvider = Provider<StoreCatalog>(
  (ref) => throw StateError('storeCatalogProvider must be overridden'),
);

final fakeStoreProvider = Provider<FakeStore>((ref) {
  final catalog = ref.watch(storeCatalogProvider);
  return FakeStore(
    ref.watch(playerStoreProvider),
    isPermanent: (id) => catalog.products[id]?.kind.isPermanent ?? false,
  );
});

/// Có cửa hàng thật và máy chủ thì chỉ thay hai provider này.
final storeGatewayProvider = Provider<StoreGateway>(
  (ref) => ref.watch(fakeStoreProvider),
);
final purchaseVerifierProvider = Provider<PurchaseVerifier>(
  (ref) => const TrustingVerifier(),
);

final purchaseIdProvider = Provider<String Function()>((ref) => newUuid);

final storeBookProvider = Provider<StoreBook>(
  (ref) => ref.watch(gameSaveProvider.select((save) => save.read(storeSlice))),
);

/// Quyền tính tại lúc danh sách giao dịch hoặc ngày thay đổi. Cần đúng từng
/// giây, như đồng hồ của gói, thì dùng `StoreController.rights`.
final storeRightsProvider = Provider<StoreRights>((ref) {
  ref.watch(todayProvider);
  return StoreRights(
    catalog: ref.watch(storeCatalogProvider),
    book: ref.watch(storeBookProvider),
    now: ref.watch(clockProvider)(),
    stagesCleared: ref.watch(
      campaignProvider.select((progress) => progress.normalCleared),
    ),
    countsTests: ref.watch(storeModeProvider) == StoreMode.test,
  );
});

final isStoreOpenProvider = Provider<bool>(
  (ref) => ref.watch(storeModeProvider) != StoreMode.off,
);

/// Quyền cộng thêm mà các feature khác dùng. Cửa hàng tắt thì không có quyền
/// nào, để người chơi không thấy số lượt tăng mà không rõ vì sao.
typedef StorePerks = ({
  int idleHours,
  int towerTurns,
  int arenaTurns,
  double gold,
  double exp,
  bool skipsVideo,
});

final storePerksProvider = Provider<StorePerks>((ref) {
  if (!ref.watch(isStoreOpenProvider)) {
    return (
      idleHours: 0,
      towerTurns: 0,
      arenaTurns: 0,
      gold: 0,
      exp: 0,
      skipsVideo: false,
    );
  }
  final rights = ref.watch(storeRightsProvider);
  return (
    idleHours: rights.idleHours,
    towerTurns: rights.towerTurns,
    arenaTurns: rights.vipPerks.arenaTurns,
    gold: rights.vipPerks.goldPercent / 100,
    exp: rights.vipPerks.expPercent / 100,
    skipsVideo: rights.hasLifeCard,
  );
});

const freeGiftKey = 'store.free';

final canClaimFreeGiftProvider = Provider<bool>(
  (ref) => !ref.watch(dailyProvider).has(freeGiftKey),
);

/// Các thẻ của màn Nạp đang có quà chờ nhận.
enum StoreTab { jade, cards, packs, fund, pass, vip }

final storeNewsProvider = Provider<Set<StoreTab>>((ref) {
  if (!ref.watch(isStoreOpenProvider)) return const {};
  final rights = ref.watch(storeRightsProvider);
  return {
    if (rights.packWaiting > 0) StoreTab.jade,
    if (rights.monthCardWaiting > 0 || rights.canClaimLifeCard) StoreTab.cards,
    if (ref.watch(canClaimFreeGiftProvider)) StoreTab.packs,
    if (rights.fundGifts.any(rights.canClaim)) StoreTab.fund,
    if (rights.passGifts(isPaid: false).any(rights.canClaim) ||
        rights.passGifts(isPaid: true).any(rights.canClaim))
      StoreTab.pass,
    if (rights.vipGifts.any(rights.canClaim) ||
        rights.canChooseSr ||
        rights.canChooseSsr)
      StoreTab.vip,
  };
});

/// Còn mức nạp lần đầu chưa nhận hết thì còn nút ở Thành Chính.
final hasFirstPayProvider = Provider<bool>((ref) {
  if (!ref.watch(isStoreOpenProvider)) return false;
  final claims = ref.watch(storeBookProvider).claims;
  return ref
      .watch(storeRightsProvider)
      .firstGifts
      .any((tier) => tier.any((gift) => !claims.contains(gift.key)));
});

final hasFirstPayNewsProvider = Provider<bool>((ref) {
  if (!ref.watch(isStoreOpenProvider)) return false;
  final rights = ref.watch(storeRightsProvider);
  return rights.firstGifts.any((tier) => tier.any(rights.canClaim));
});
