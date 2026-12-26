import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/core_di.dart';
import '../../../dailies/dailies_di.dart';
import '../../../dailies/domain/repositories/dailies_repository.dart';
import '../../../dailies/domain/run_report.dart';
import '../../../progression/domain/repositories/progress_repository.dart';
import '../../../progression/progression_di.dart';
import '../../domain/balance.dart';
import '../../domain/entities/checkpoint.dart';
import '../../domain/entities/run_state.dart';
import '../../domain/entities/stat_type.dart';
import '../../domain/entities/upgrade_card.dart';
import '../../domain/entities/weapon.dart';
import '../../domain/repositories/checkpoint_repository.dart';
import '../../domain/shop.dart';
import '../../domain/upgrade_cards_roller.dart';
import '../../gameplay_di.dart';
import 'first_weapon_provider.dart';
import 'resume_request_provider.dart';
import 'selected_map_provider.dart';

final runProvider = NotifierProvider.autoDispose<RunNotifier, RunState>(
  RunNotifier.new,
);

/// Điều khiển các bước chuyển của một ván. Lời gọi không hợp với [RunPhase]
/// hiện tại bị bỏ qua, nên bấm đúp nút không nhận thưởng hay chuyển màn hai lần.
class RunNotifier extends Notifier<RunState> {
  late Random _random;
  late ProgressRepository _progress;
  late CheckpointRepository _checkpoint;
  late DailiesRepository _dailies;

  @override
  RunState build() {
    _random = ref.watch(randomProvider);
    _progress = ref.watch(progressRepositoryProvider);
    _checkpoint = ref.watch(checkpointRepositoryProvider);
    _dailies = ref.watch(dailiesRepositoryProvider);
    // Người chơi bấm "Tiếp tục màn N" và vẫn còn ván dở: dựng lại từ đó.
    final saved = _checkpoint.current;
    if (ref.read(resumeRequestProvider) && saved != null) {
      return RunState.resume(
        mapIndex: saved.mapIndex,
        wave: saved.wave,
        loadout: saved.loadout,
        wallet: saved.wallet,
        usedRevive: saved.usedRevive,
      );
    }
    return _newRun();
  }

  RunState _newRun() => RunState.start(
    character: Balance.characters[_progress.current.skin]!,
    firstWeapon: ref.read(firstWeaponProvider),
    permanentBonus: _progress.current.permanentStatBonus,
    startingGems: _progress.current.permanentStartingGems,
    mapIndex: ref.read(selectedMapProvider),
  );

  void pause() => _move(from: RunPhase.playing, to: RunPhase.paused);

  void resume() => _move(from: RunPhase.paused, to: RunPhase.playing);

  void abandon() {
    if (state.phase == RunPhase.paused) _finish(RunEnding.abandoned);
  }

  void win() {
    if (state.phase != RunPhase.playing) return;
    // Hạ trùm cũng là qua một màn (màn 10).
    final streak = state.clearStreak + 1;
    state = state.copyWith(
      levelsCleared: state.levelsCleared + 1,
      clearStreak: streak,
      noReviveStreak: max(state.noReviveStreak, streak),
    );
    _finish(RunEnding.won);
  }

  /// Hết giờ mà trùm còn sống: vào thẳng kết quả, không mời hồi sinh.
  void loseToClock() {
    if (state.phase == RunPhase.playing) _finish(RunEnding.timeUp);
  }

  void updateClock(int secondsLeft) {
    if (state.phase != RunPhase.playing) return;
    state = state.copyWith(secondsLeft: max(0, secondsLeft));
  }

  void updateBossHp(double hp) {
    if (state.phase != RunPhase.playing) return;
    state = state.copyWith(bossHp: max(0, hp.ceil()));
  }

  /// Ghi một quái bị hạ. [group] là nhóm vũ khí ra đòn kết liễu, để đếm cho
  /// nhiệm vụ "hạ quái bằng một nhóm"; null thì chỉ cộng tổng.
  void addKill([WeaponGroup? group]) {
    if (state.phase != RunPhase.playing) return;
    var byGroup = state.killsByGroup;
    if (group != null) {
      byGroup = {...byGroup, group: (byGroup[group] ?? 0) + 1};
    }
    state = state.copyWith(kills: state.kills + 1, killsByGroup: byGroup);
  }

  void takeDamage(int amount) {
    if (state.phase != RunPhase.playing) return;
    if (amount >= state.hp) return die();
    state = state.copyWith(hp: state.hp - amount);
  }

  void heal(int amount) {
    if (state.phase != RunPhase.playing || state.hp >= state.maxHp) return;
    state = state.copyWith(hp: min(state.maxHp, state.hp + amount));
  }

  void collectGems(int amount) {
    if (state.phase != RunPhase.playing) return;
    state = state.copyWith(
      wallet: state.wallet.collect(
        amount,
        bonusPercent: state.loadout.stats[StatType.gems],
      ),
      gemsThisWave: state.gemsThisWave + amount,
      gemsCollected: state.gemsCollected + amount,
    );
  }

  /// Đợt đã xong và ngọc đã về hết. Dừng ở màn "Qua màn" để báo kết quả màn,
  /// thưởng ngọc qua màn (chỉ là tiền, không cộng XP) và lưu ván dở sang màn kế.
  /// [gemsLeftBehind] là ngọc còn trên sân vừa biến mất, chỉ để hiện cho người
  /// chơi.
  void clearWave({int gemsLeftBehind = 0}) {
    if (state.phase != RunPhase.playing) return;
    final streak = state.clearStreak + 1;
    state = state.copyWith(
      phase: RunPhase.levelCleared,
      secondsLeft: 0,
      wallet: state.wallet.addMoney(Balance.levelClearGems),
      gemsLeftBehind: gemsLeftBehind,
      levelsCleared: state.levelsCleared + 1,
      clearStreak: streak,
      noReviveStreak: max(state.noReviveStreak, streak),
    );
    // Lưu ngay để "Thoát ra vẫn chơi tiếp được từ màn N+1" là đúng. Mua bán ở
    // cửa hàng sau đó sẽ ghi đè bằng trang bị mới ở [leaveShop].
    _saveCheckpoint(atWave: state.wave + 1);
  }

  /// Rời màn "Qua màn": sang Lên cấp nếu còn lượt, không thì vào Cửa hàng.
  void continueAfterClear() {
    if (state.phase != RunPhase.levelCleared) return;
    _offerUpgradeOrMoveOn();
  }

  void chooseUpgrade(UpgradeCard card) {
    if (state.phase != RunPhase.levelUp || !state.cards.contains(card)) return;
    state = state.copyWith(
      loadout: state.loadout.addUpgrade(card),
      wallet: state.wallet.useUpgrade(),
    );
    _offerUpgradeOrMoveOn();
  }

  /// Phần thưởng của video, không giới hạn số lần.
  void rerollUpgrades() {
    if (state.phase != RunPhase.levelUp) return;
    state = state.copyWith(cards: _rollCards(), usedRewardedAd: true);
  }

  /// Trả về false khi không đủ ngọc hoặc không còn chỗ.
  bool buy(int slot) {
    final bought = _openShop?.buy(
      slot,
      wallet: state.wallet,
      loadout: state.loadout,
    );
    if (bought == null) return false;
    // Mua đồ (không phải vũ khí) thì số món trong loadout tăng.
    final boughtItem = bought.loadout.items.length > state.loadout.items.length;
    state = state.copyWith(
      shop: bought.shop,
      wallet: bought.wallet,
      loadout: bought.loadout,
      itemsBought: boughtItem ? state.itemsBought + 1 : null,
    );
    return true;
  }

  void toggleHeld(int slot) =>
      state = state.copyWith(shop: _openShop?.toggleHeld(slot));

  bool rerollShop() {
    final rerolled = _openShop?.reroll(_random, state.wallet);
    if (rerolled == null) return false;
    state = state.copyWith(shop: rerolled.shop, wallet: rerolled.wallet);
    return true;
  }

  /// Phần thưởng của video, không giới hạn số lần.
  bool rerollShopFree() {
    final rerolled = _openShop?.rerollFree(_random);
    if (rerolled == null) return false;
    state = state.copyWith(shop: rerolled, usedRewardedAd: true);
    return true;
  }

  /// Phần thưởng của video, không giới hạn số lần.
  void collectVideoGems() {
    if (_openShop == null) return;
    state = state.copyWith(
      wallet: state.wallet.addMoney(Balance.videoGems),
      usedRewardedAd: true,
    );
  }

  /// Phần thưởng của video ở màn kết quả, không cộng XP.
  void collectVideoCoins() {
    if (state.phase != RunPhase.finished) return;
    state = state.copyWith(
      videoCoins: state.videoCoins + Balance.videoCoins,
      usedRewardedAd: true,
    );
    _progress.save(_progress.current.addCoins(Balance.videoCoins));
  }

  /// Trả về false khi không có món thứ hai giống hệt.
  bool mergeWeapon(int index) {
    final merged = _openShop == null ? null : state.loadout.mergeAt(index);
    if (merged == null) return false;
    state = state.copyWith(
      loadout: merged,
      weaponsMerged: state.weaponsMerged + 1,
    );
    return true;
  }

  /// Trả về false khi đó là vũ khí cuối cùng.
  bool sellWeaponAt(int index) {
    if (_openShop == null) return false;
    final sold = sellWeapon(
      index,
      wallet: state.wallet,
      loadout: state.loadout,
    );
    if (sold == null) return false;
    state = state.copyWith(wallet: sold.wallet, loadout: sold.loadout);
    return true;
  }

  Shop? get _openShop => state.phase == RunPhase.shop ? state.shop : null;

  void die() {
    if (state.phase != RunPhase.playing) return;
    state = state.copyWith(hp: 0, phase: RunPhase.reviving);
  }

  /// Phần thưởng của video, không giới hạn số lần. Đồng hồ của đợt chạy tiếp.
  void revive() {
    if (state.phase != RunPhase.reviving) return;
    state = state.copyWith(
      hp: (state.maxHp * Balance.reviveHpRatio).round(),
      phase: RunPhase.playing,
      usedRewardedAd: true,
      // Đã hồi sinh: mất cơ hội sao 2 và cắt chuỗi "qua màn liền không hồi sinh".
      usedRevive: true,
      clearStreak: 0,
    );
  }

  void declineRevive() {
    if (state.phase == RunPhase.reviving) _finish(RunEnding.died);
  }

  /// Công cụ thử: coi như vừa xong đợt [wave]. Không có tác dụng ở bản release.
  void debugClearWave(int wave) {
    if (!kDebugMode || state.phase != RunPhase.playing) return;
    if (wave >= Balance.waveCount) return win();
    state = state.copyWith(wave: wave);
    clearWave();
  }

  void _offerUpgradeOrMoveOn() {
    if (state.wallet.pendingUpgrades > 0) {
      state = state.copyWith(phase: RunPhase.levelUp, cards: _rollCards());
    } else {
      state = state.copyWith(
        phase: RunPhase.shop,
        cards: const [],
        shop: Shop.open(_random, clearedWave: state.wave, previous: state.shop),
      );
    }
  }

  List<UpgradeCard> _rollCards() => rollUpgradeCards(
    _random,
    level: state.wallet.choosingLevel,
    stats: state.loadout.stats,
  );

  void leaveShop() {
    if (state.phase != RunPhase.shop) return;
    final wave = state.wave + 1;
    state = state.copyWith(
      phase: RunPhase.playing,
      wave: wave,
      secondsLeft: Balance.waveSeconds[wave - 1],
      hp: state.maxHp,
      gemsThisWave: 0,
      gemsLeftBehind: 0,
    );
    _saveCheckpoint();
  }

  /// Lưu ván dở, để thoát ra vào lại chơi tiếp từ đầu màn [atWave] (mặc định là
  /// màn hiện tại).
  void _saveCheckpoint({int? atWave}) {
    _checkpoint.save(
      Checkpoint(
        mapIndex: state.mapIndex,
        wave: atWave ?? state.wave,
        skinNumber: _progress.current.skin.number,
        loadout: state.loadout,
        wallet: state.wallet,
        usedRevive: state.usedRevive,
      ),
    );
  }

  /// Ghi thưởng ngay khi ván kết thúc, để tắt app ở màn kết quả không mất xu.
  /// Hạ trùm bản đồ thì mở bản đồ kế.
  void _finish(RunEnding ending) {
    final before = _progress.current;
    final won = ending == RunEnding.won;
    var progress = before.withFinishedRun(
      score: state.score,
      coins: state.coins,
      completed: ending != RunEnding.abandoned,
    );
    var runStarMask = 0;
    var newStarMask = 0;
    var starCoins = 0;
    if (won) {
      progress = progress.clearedMap(state.mapIndex);
      runStarMask = _starMask();
      final earned = progress.earnStars(state.mapIndex, runStarMask);
      progress = earned.progress;
      newStarMask = earned.newStars;
      starCoins = earned.coins;
    }
    _progress.save(progress);
    _recordDailyQuests(won: won);
    // Ván đã kết thúc (thắng, thua, hết giờ hay bỏ ván): xoá ván dở. Chết không
    // hồi sinh thì lần sau chơi lại từ màn 1 của bản đồ.
    _checkpoint.clear();
    state = state.copyWith(
      phase: RunPhase.finished,
      ending: ending,
      unlockedNewMap: won && progress.unlockedMaps > before.unlockedMaps,
      runStarMask: runStarMask,
      newStarMask: newStarMask,
      starCoins: starCoins,
    );
  }

  /// Ba sao của ván thắng: bit 0 hạ trùm (luôn có khi thắng), bit 1 không hồi
  /// sinh suốt ván, bit 2 còn từ nửa máu lúc hạ trùm.
  int _starMask() {
    var mask = 1; // hạ trùm
    if (!state.usedRevive) mask |= 1 << 1;
    if (state.hp >= state.maxHp * Balance.star3HpRatio) mask |= 1 << 2;
    return mask;
  }

  /// Cộng kết quả ván vào nhiệm vụ hằng ngày. Repository tự lo việc sang ngày.
  void _recordDailyQuests({required bool won}) {
    _dailies.recordRun(
      RunReport(
        kills: state.kills,
        gems: state.gemsCollected,
        levelsCleared: state.levelsCleared,
        itemsBought: state.itemsBought,
        weaponsMerged: state.weaponsMerged,
        bossKills: won ? 1 : 0,
        oneGroupKills: state.bestGroupKills,
        noReviveStreak: state.noReviveStreak,
        inRunLevel: state.wallet.level,
      ),
    );
  }

  void _move({required RunPhase from, required RunPhase to}) {
    if (state.phase == from) state = state.copyWith(phase: to);
  }
}
