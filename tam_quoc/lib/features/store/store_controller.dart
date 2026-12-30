import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_strings.dart';
import '../../core/core_di.dart';
import '../../core/entities/activity.dart';
import '../../core/entities/game_resource.dart';
import '../../core/entities/resource_bag.dart';
import '../../core/entities/reward.dart';
import '../../core/storage/game_save.dart';
import '../../core/time/game_day.dart';
import '../battle/battle_di.dart';
import '../campaign/campaign_di.dart';
import '../campaign/domain/entities/stage.dart';
import '../dispatch/dispatch_di.dart';
import '../heroes/heroes_di.dart';
import '../inventory/inventory_di.dart';
import '../mail/mail_di.dart';
import '../pass/pass_di.dart';
import '../profile/profile_di.dart';
import 'domain/entities/purchase.dart';
import 'domain/entities/store_book.dart';
import 'domain/entities/store_catalog.dart';
import 'domain/entities/store_mode.dart';
import 'domain/services/store_gateway.dart';
import 'domain/services/store_rights.dart';
import 'store_di.dart';

/// [waiting] là chưa biết đã trừ tiền hay chưa: giao dịch được giữ lại để kiểm.
enum BuyStatus { done, cancelled, waiting, blocked }

typedef BuyResult = ({BuyStatus status, Reward reward});

final storeControllerProvider = Provider<StoreController>(StoreController.new);

class StoreController {
  StoreController(this._ref);

  final Ref _ref;

  /// Các giao dịch đang chờ cửa hàng trả lời trong lần chạy này.
  final _open = <String>{};

  bool get _isTest => _ref.read(storeModeProvider) == StoreMode.test;
  GameSave get _save => _ref.read(gameSaveProvider.notifier);

  /// Quyền tính tại đúng lúc gọi.
  StoreRights rights() => _rightsOf(_ref.read(storeBookProvider));

  StoreRights _rightsOf(StoreBook book) => StoreRights(
    catalog: _ref.read(storeCatalogProvider),
    book: book,
    now: _ref.read(clockProvider)(),
    stagesCleared: _ref.read(campaignProvider).normalCleared,
    countsTests: _isTest,
  );

  // Mua

  Future<BuyResult> buy(String productId) async {
    final product = _ref.read(storeCatalogProvider).products[productId]!;
    final now = rights();
    if (!_ref.read(isStoreOpenProvider) ||
        now.blockOf(product) != PurchaseBlock.none) {
      return (status: BuyStatus.blocked, reward: Reward.none);
    }
    final purchase = Purchase(
      id: _ref.read(purchaseIdProvider)(),
      productId: productId,
      price: product.price,
      time: now.now,
      period: now.periodOf(product.kind),
      isTest: _isTest,
    );
    // Ghi trước khi hỏi cửa hàng: tắt app giữa chừng thì lần sau còn biết để
    // kiểm lại.
    _update((book) => book.put(purchase));
    _open.add(purchase.id);
    try {
      final (:answer, :receipt) = await _ref
          .read(storeGatewayProvider)
          .buy(
            purchaseId: purchase.id,
            productId: productId,
            price: product.price,
          );
      switch (answer) {
        case StoreAnswer.cancelled:
          _update((book) => book.drop(purchase.id));
          return (status: BuyStatus.cancelled, reward: Reward.none);
        case StoreAnswer.unknown:
          return (status: BuyStatus.waiting, reward: Reward.none);
        case StoreAnswer.paid:
          final reward = await _settle(receipt!);
          return reward == null
              ? (status: BuyStatus.waiting, reward: Reward.none)
              : (status: BuyStatus.done, reward: reward);
      }
    } finally {
      _open.remove(purchase.id);
    }
  }

  /// Trao nốt các lần mua dang dở. Gọi lúc mở app, lúc quay lại app và khi
  /// người chơi bấm Kiểm Tra Lại. Null khi không có gì để trao.
  Future<Reward?> resume() async {
    if (!_ref.read(isStoreOpenProvider)) return null;
    final receipts = await _ref.read(storeGatewayProvider).unfinished();
    final given = await _settleAll(
      receipts.where((it) => !_open.contains(it.purchaseId)),
    );
    // Cửa hàng không có biên nhận thì chưa hề trừ tiền.
    final known = {for (final it in receipts) it.purchaseId};
    final stale = _ref
        .read(storeBookProvider)
        .purchases
        .where(
          (it) =>
              it.state == PurchaseState.pending &&
              !known.contains(it.id) &&
              !_open.contains(it.id),
        )
        .map((it) => it.id)
        .toList();
    if (stale.isNotEmpty) {
      _update((book) => stale.fold(book, (book, id) => book.drop(id)));
    }
    return given;
  }

  /// Lấy lại Thẻ Trọn Đời và quỹ đã mua. Trả về số gói lấy lại được.
  Future<int> restore() async {
    if (!_ref.read(isStoreOpenProvider)) return 0;
    var count = 0;
    for (final receipt in await _ref.read(storeGatewayProvider).owned()) {
      if (await _settle(receipt) != null) count++;
    }
    return count;
  }

  Future<Reward?> _settleAll(Iterable<StoreReceipt> receipts) async {
    Reward? total;
    for (final receipt in receipts) {
      final reward = await _settle(receipt);
      if (reward != null) total = (total ?? Reward.none) + reward;
    }
    return total;
  }

  /// Nơi duy nhất đổi một biên nhận thành quà. Null khi không trao gì: biên
  /// nhận sai, hoặc mã này đã trao rồi.
  Future<Reward?> _settle(StoreReceipt receipt) async {
    final gateway = _ref.read(storeGatewayProvider);
    final product = _ref.read(storeCatalogProvider).products[receipt.productId];
    if (product == null) return null;
    final isValid = await _ref.read(purchaseVerifierProvider).isValid(receipt);
    if (!isValid) {
      _update((book) => book.drop(receipt.purchaseId));
      return null;
    }
    final reward = _save.commit((draft) {
      final book = draft.read(storeSlice);
      final now = _rightsOf(book);
      final purchase =
          book.find(receipt.purchaseId) ??
          // Tiến trình đã bị xóa hoặc thay sau khi trả tiền.
          Purchase(
            id: receipt.purchaseId,
            productId: product.id,
            price: product.price,
            time: now.now,
            period: now.periodOf(product.kind),
            isTest: _isTest,
          );
      if (purchase.state == PurchaseState.granted ||
          purchase.state == PurchaseState.refunded) {
        return null;
      }
      final bought = Reward(resources: product.reward.resources.asPaid);
      final reward =
          bought +
          Reward(
            items: product.reward.items,
            shards: product.reward.shards,
            heroes: product.reward.heroes,
            gear: product.reward.gear,
          ) +
          (now.doubles(product) ? product.reward : Reward.none);
      // Đổi trạng thái và trao quà nằm chung một lần ghi, nên không bao giờ
      // trao hai lần hay mất quà.
      draft.write(
        storeSlice,
        book.put(purchase.withState(PurchaseState.granted)),
      );
      _give(draft, reward, isTest: purchase.isTest);
      return reward;
    });
    await gateway.finish(receipt);
    return reward;
  }

  // Quà theo mốc

  Reward? claim(String key) => claimAll([key]);

  /// Nhận mọi mốc trong [keys] đã đủ điều kiện và chưa nhận.
  Reward? claimAll(Iterable<String> keys) {
    if (!_ref.read(isStoreOpenProvider)) return null;
    final wanted = keys.toSet();
    final now = rights();
    final gifts = [
      for (final gift in now.allGifts)
        if (wanted.contains(gift.key) && now.canClaim(gift)) gift,
    ];
    if (gifts.isEmpty) return null;
    return _save.commit((draft) {
      var total = Reward.none;
      for (final gift in gifts) {
        final isTest = _needsTests(now, gift.key);
        draft.update(
          storeSlice,
          (book) => book.claim(gift.key, isTest: isTest),
        );
        _give(draft, gift.reward, isTest: isTest);
        total += gift.reward;
      }
      return total;
    });
  }

  /// Bỏ giao dịch thử đi thì có còn được quà này không.
  static bool _needsTests(StoreRights rights, String key) => !rights
      .withoutTests
      .allGifts
      .any((gift) => gift.key == key && gift.isReached);

  Reward? claimMonthCard() {
    final now = rights();
    final days = now.monthCardWaiting;
    if (days == 0) return null;
    final card = now.catalog.only(ProductKind.monthCard);
    return _claimMarked(
      _jade(days * now.catalog.monthCardJade) +
          _income(days * card.incomeHours),
      (book) => book.copyWith(cardDays: book.cardDays + days),
      isTest: now.withoutTests.monthCardWaiting < days,
    );
  }

  Reward? claimIncomePack() {
    final now = rights();
    final days = now.packWaiting;
    if (days == 0) return null;
    return _claimMarked(
      _income(days * now.catalog.incomePack.incomeHours),
      (book) => book.copyWith(packDays: book.packDays + days),
      isTest: now.withoutTests.packWaiting < days,
    );
  }

  /// Trao [reward] và ghi đã nhận trong cùng một lần lưu.
  Reward _claimMarked(
    Reward reward,
    StoreBook Function(StoreBook book) mark, {
    required bool isTest,
  }) {
    _save.commit((draft) {
      draft.update(storeSlice, mark);
      _give(draft, reward, isTest: isTest);
    });
    return reward;
  }

  /// Vàng, kinh nghiệm, đột phá đan của chừng này giờ treo máy, theo thu nhập
  /// lúc nhận. Không kèm rương để số quà đoán trước được.
  Reward _income(int hours) => _ref
      .read(campaignControllerProvider)
      .idleGain(Duration(hours: hours))
      .resourcesOnly;

  Reward? claimLifeCard() {
    final now = rights();
    if (!now.canClaimLifeCard) return null;
    final reward = _jade(now.catalog.lifeCardJade);
    _save.commit((draft) {
      draft.update(storeSlice, (book) => book.copyWith(lifeCardDay: now.today));
      _give(draft, reward, isTest: !now.withoutTests.hasLifeCard);
    });
    return reward;
  }

  Reward? claimFreeGift() {
    if (!_ref.read(canClaimFreeGiftProvider)) return null;
    final now = rights();
    final gift = now.catalog.freeGift;
    final real = now.withoutTests.vipPerks.freeGift;
    _save.commit((draft) {
      _ref.read(dailyMarkerProvider)(draft, freeGiftKey);
      _give(draft, gift.times(real), isTest: false);
      _give(draft, gift.times(now.vipPerks.freeGift - real), isTest: true);
    });
    return gift.times(now.vipPerks.freeGift);
  }

  Reward? chooseSsr(String heroId) {
    final now = rights();
    if (!now.canChooseSsr) return null;
    final isTest = !now.withoutTests.vipPerks.canChooseSsr;
    return _claimMarked(
      Reward(heroes: [heroId]),
      isTest: isTest,
      (book) => book.claim(StoreRights.ssrChoice, isTest: isTest),
    );
  }

  Reward? chooseSr(String heroId) {
    final now = rights();
    if (!now.canChooseSr || !now.catalog.weeklySr.contains(heroId)) return null;
    return _claimMarked(
      Reward(heroes: [heroId]),
      isTest: !now.withoutTests.vipPerks.canChooseSr,
      (book) => book.copyWith(heroWeek: now.today.week),
    );
  }

  static Reward _jade(int amount) =>
      Reward(resources: ResourceBag({GameResource.jade: amount}));

  /// Mọi quà của cửa hàng nạp đi qua đây để phần mua thử luôn được ghi lại.
  void _give(SaveDraft draft, Reward reward, {required bool isTest}) {
    if (reward.isEmpty) return;
    _ref.read(rewardGranterProvider).grant(draft, reward);
    if (isTest) _noteTest(draft, reward);
  }

  void _noteTest(SaveDraft draft, Reward reward) => draft.update(
    storeSlice,
    (book) => book.copyWith(testGifts: book.testGifts + reward),
  );

  // Việc khác

  void saveLimits({required int? monthlyLimit, required int? birthYear}) =>
      _update(
        (book) =>
            book.withLimits(monthlyLimit: monthlyLimit, birthYear: birthYear),
      );

  /// Chương có gói phá ải đáng mời lúc này; null khi hôm nay đã mời rồi. Gọi
  /// xong là tính một lần mời.
  int? takeInvite() {
    if (!_ref.read(isStoreOpenProvider) || _hasJustLost) return null;
    final now = rights();
    if (!now.today.startsAfter(now.book.popupDay)) return null;
    final chapter = now.catalog
        .of(ProductKind.stage)
        .where((it) => now.blockOf(it) == PurchaseBlock.none)
        .lastOrNull
        ?.chapter;
    if (chapter == null) return null;
    _update((book) => book.copyWith(popupDay: now.today));
    return chapter;
  }

  /// Sang mùa hay tháng mới thì gửi quà chưa nhận vào thư, không để mất.
  void startDay() {
    final now = rights();
    final season = now.season;
    final isNewSeason = season > now.book.season;
    final month = StoreRights.monthOf(now.now);
    final waiting = !_ref.read(isStoreOpenProvider)
        ? const <StoreGift>[]
        : [
            if (isNewSeason) ...[
              ...now.passGifts(isPaid: false),
              ...now.passGifts(isPaid: true),
            ],
            for (final past in {
              for (final it in now.paid) StoreRights.monthOf(it.time),
            })
              if (past < month) ...now.monthGifts(past),
          ].where(now.canClaim).toList();
    if (!isNewSeason && waiting.isEmpty) return;
    _save.commit((draft) {
      var total = Reward.none;
      for (final gift in waiting) {
        final isTest = _needsTests(now, gift.key);
        draft.update(
          storeSlice,
          (book) => book.claim(gift.key, isTest: isTest),
        );
        if (isTest) _noteTest(draft, gift.reward);
        total += gift.reward;
      }
      if (!total.isEmpty) {
        _ref
            .read(mailControllerProvider)
            .send(
              draft,
              title: AppStrings.storeMailTitle,
              text: AppStrings.storeMailText,
              reward: total,
            );
      }
      if (isNewSeason) {
        draft.update(
          storeSlice,
          (book) => book.copyWith(season: season, passPoints: 0),
        );
      }
    });
  }

  /// Trận gần nhất là thua thì không mời mua gì.
  bool _hasJustLost = false;

  /// Đếm điểm VIP từ video và mở gói phá ải, trong cùng lần lưu với việc đó.
  void onActivity(SaveDraft draft, Activity activity) {
    final catalog = _ref.read(storeCatalogProvider);
    switch (activity) {
      case Activity.video:
        final book = _pointsToday(draft);
        if (book.videos >= catalog.vipVideos) return;
        draft.write(
          storeSlice,
          book.copyWith(
            videos: book.videos + 1,
            freeVipPoints: book.freeVipPoints + catalog.videoVipPoints,
          ),
        );
      case Activity.defeat:
        _hasJustLost = true;
      case Activity.stageCleared:
        _hasJustLost = false;
        final cleared = draft.read(campaignSlice).normalCleared;
        final chapter = cleared ~/ Stage.perChapter;
        final book = draft.read(storeSlice);
        if (cleared % Stage.perChapter != 0 ||
            book.stageOffers.containsKey(chapter) ||
            !catalog.of(ProductKind.stage).any((it) => it.chapter == chapter)) {
          return;
        }
        draft.write(
          storeSlice,
          book.copyWith(
            stageOffers: {
              ...book.stageOffers,
              chapter: _ref.read(clockProvider)(),
            },
          ),
        );
      default:
        return;
    }
  }

  /// Điểm nhiệm vụ ngày cũng là điểm Chiến Lệnh; đủ 100 thì thêm điểm VIP.
  void onDailyPoints(SaveDraft draft, int points) {
    final book = _pointsToday(draft);
    final before = book.questPoints;
    final after = before + points;
    draft.write(
      storeSlice,
      book.copyWith(
        questPoints: after,
        passPoints: book.passPoints + points,
        freeVipPoints: before < fullDayPoints && after >= fullDayPoints
            ? book.freeVipPoints +
                  _ref.read(storeCatalogProvider).questVipPoints
            : null,
      ),
    );
  }

  StoreBook _pointsToday(SaveDraft draft) {
    final book = draft.read(storeSlice);
    final today = GameDay.of(_ref.read(clockProvider)());
    return today.startsAfter(book.pointsDay)
        ? book.copyWith(pointsDay: today, questPoints: 0, videos: 0)
        : book;
  }

  /// Xóa mọi giao dịch thử, lấy lại quà của chúng nếu còn trong túi. Phần đã
  /// tiêu, đã dùng để nâng cấp thì để nguyên.
  void eraseTests() {
    if (!_isTest) return;
    _save.commit((draft) {
      final book = draft.read(storeSlice);
      final gifts = book.testGifts;
      final clean = book.copyWith(
        purchases: [
          for (final it in book.purchases)
            if (!it.isTest) it,
        ],
        claims: book.claims.difference(book.testClaims),
        testClaims: const {},
        testGifts: Reward.none,
      );
      final after = _rightsOf(clean);
      draft
        ..write(
          storeSlice,
          clean.copyWith(
            cardDays: clean.cardDays.clamp(0, after.monthCardReady),
            packDays: clean.packDays.clamp(0, after.packReady),
            heroWeek: after.vipPerks.canChooseSr ? null : 0,
          ),
        )
        ..update(walletSlice, (wallet) => wallet.takeBack(gifts.resources));
      _takeItems(draft, gifts);
      for (final id in gifts.heroes) {
        _takeHero(draft, id);
      }
      for (final type in gifts.gear) {
        _takeGear(draft, type);
      }
    });
    _ref.read(fakeStoreProvider).clear();
  }

  void _takeItems(SaveDraft draft, Reward gifts) =>
      draft.update(bagSlice, (bag) {
        var next = bag;
        int left(int have, int given) => have < given ? have : given;
        for (final MapEntry(:key, :value) in gifts.items.entries) {
          next = next.addItem(key, -left(next.countOf(key), value));
        }
        for (final MapEntry(:key, :value) in gifts.shards.entries) {
          next = next.addShards(key, -left(next.shardsOf(key), value));
        }
        return next;
      });

  /// Còn bản trùng thì bớt một bản. Tướng chưa nuôi và không đứng ở đội nào thì
  /// rời đi; đã nuôi hoặc đang dùng thì ở lại, để không làm hỏng đội hình.
  void _takeHero(SaveDraft draft, String id) {
    final roster = draft.read(rosterSlice);
    final hero = roster[id];
    if (hero == null) return;
    if (hero.copies > 0) {
      draft.write(
        rosterSlice,
        roster.update(id, (it) => it.copyWith(copies: it.copies - 1)),
      );
      return;
    }
    final isFresh = hero.level == 1 && hero.stars == 1 && hero.gear.isEmpty;
    if (isFresh && !_isPosted(draft, id)) {
      draft.write(rosterSlice, roster.without(id));
    }
  }

  /// Mã tướng còn được nhắc tới trong đội hình, chuyến đi, Vượt Quan hay ảnh
  /// đại diện.
  static bool _isPosted(SaveDraft draft, String heroId) {
    bool mentions<T extends Object>(SaveSlice<T> slice) =>
        jsonEncode(slice.encode(draft.read(slice))).contains('"$heroId"');
    return mentions(lineupsSlice) ||
        mentions(dispatchSlice) ||
        mentions(passSlice) ||
        mentions(profileSlice);
  }

  void _takeGear(SaveDraft draft, String typeId) {
    final worn = draft.read(rosterSlice).wornGear;
    final armory = draft.read(armorySlice);
    final spare = armory.items.values
        .where(
          (it) => it.typeId == typeId && it.level == 0 && !worn.contains(it.id),
        )
        .firstOrNull;
    if (spare != null) draft.write(armorySlice, armory.remove([spare.id]));
  }

  void _update(StoreBook Function(StoreBook book) change) =>
      _save.commit((draft) => draft.update(storeSlice, change));
}
