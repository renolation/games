import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/misc.dart';

import '../core/constants/app_strings.dart';
import '../core/constants/store_strings.dart';
import '../core/core_di.dart';
import '../core/drawing/hero_art.dart';
import '../core/entities/game_feature.dart';
import '../core/entities/reward.dart';
import '../core/storage/game_save.dart';
import '../core/storage/key_value_store.dart';
import '../core/storage/save_document.dart';
import '../core/widgets/game_tab_bar.dart';
import '../core/widgets/home_tab_bar.dart';
import '../features/account/account_di.dart';
import '../features/account/domain/entities/character.dart';
import '../features/ads/ads_di.dart';
import '../features/ads/data/video_codecs.dart';
import '../features/arena/arena_di.dart' hide arenaSlice;
import '../features/arena/data/arena_codecs.dart';
import '../features/battle/battle_di.dart';
import '../features/battle/data/hero_catalog_parser.dart';
import '../features/battle/domain/entities/hero_profile.dart';
import '../features/battle/domain/entities/lineup.dart';
import '../features/camp/camp_di.dart' hide campSlice;
import '../features/camp/data/camp_codecs.dart';
import '../features/camp/domain/entities/camp.dart';
import '../features/campaign/campaign_di.dart' hide campaignSlice;
import '../features/campaign/data/campaign_codecs.dart';
import '../features/campaign/domain/entities/stage.dart';
import '../features/city/city_di.dart';
import '../features/codex/codex_di.dart' hide codexSlice;
import '../features/codex/data/codex_codecs.dart' hide codexSlice;
import '../features/daily_boss/daily_boss_di.dart' hide dailyBossSlice;
import '../features/daily_boss/data/daily_boss_codecs.dart';
import '../features/dispatch/data/dispatch_codecs.dart' hide dispatchSlice;
import '../features/dispatch/dispatch_di.dart' hide dispatchSlice;
import '../features/guide/data/guide_codec.dart';
import '../features/guide/domain/entities/guide_book.dart';
import '../features/guide/guide_di.dart';
import '../features/heroes/data/hero_codecs.dart';
import '../features/heroes/domain/entities/roster.dart';
import '../features/heroes/domain/services/hero_training.dart';
import '../features/heroes/heroes_di.dart' hide rosterSlice;
import '../features/inventory/data/chest_codec.dart';
import '../features/inventory/inventory_controller.dart';
import '../features/pass/data/pass_codecs.dart' hide passSlice;
import '../features/pass/pass_di.dart';
import '../features/profile/data/profile_codec.dart' show parseLordRewards;
import '../features/profile/domain/entities/profile.dart';
import '../features/profile/profile_di.dart';
import '../features/puzzle/data/puzzle_codecs.dart' hide puzzleSlice;
import '../features/puzzle/puzzle_di.dart' hide puzzleSlice;
import '../features/quests/data/quest_codecs.dart' hide questSlice;
import '../features/quests/quests_di.dart';
import '../features/recruit/data/recruit_codecs.dart' hide recruitSlice;
import '../features/recruit/recruit_di.dart';
import '../features/store/data/store_codecs.dart' hide storeSlice;
import '../features/store/store_controller.dart';
import '../features/store/store_di.dart';
import '../features/story/data/story_codec.dart';
import '../features/story/story_di.dart';
import '../features/tower/data/tower_codecs.dart';
import '../features/tower/tower_di.dart' hide towerSlice;
import '../features/tutorial/data/tutorial_codecs.dart' hide tutorialSlice;
import '../features/tutorial/tutorial_di.dart';
import '../features/welfare/data/welfare_codecs.dart';
import '../features/welfare/welfare_di.dart';
import 'day_change.dart';

/// Nạp mọi dữ liệu cố định trước khi vẽ màn đầu tiên, để cả game đọc đồng bộ.
/// Dữ liệu này đi kèm app nên lỗi ở đây là lỗi bản dựng.
Future<List<Override>> loadGame(
  AssetBundle bundle, {
  required KeyValueStore store,
}) async {
  Future<String> read(String name) =>
      bundle.loadString('assets/data/$name.json');
  final (
    heroesJson,
    stagesJson,
    economyJson,
    townJson,
    tutorialJson,
    guideJson,
    storyJson,
    trialsJson,
    manifest,
  ) = await (
    read('heroes'),
    read('stages'),
    read('economy'),
    read('town'),
    read('tutorial'),
    read('guide'),
    read('story'),
    read('trials'),
    AssetManifest.loadFromAssetBundle(bundle),
  ).wait;
  final passJson = await read('pass');
  final codexJson = await read('codex');
  final dispatchJson = await read('dispatch');
  final puzzlesJson = await read('puzzles');
  final storeJson = await read('store');
  final heroes = HeroCatalogParser.parse(heroesJson);
  final economy = jsonDecode(economyJson) as Map<String, Object?>;
  final town = jsonDecode(townJson) as Map<String, Object?>;
  final trials = jsonDecode(trialsJson) as Map<String, Object?>;
  final start = Reward.fromJson(economy['start']! as Map<String, Object?>);

  return [
    keyValueStoreProvider.overrideWithValue(store),
    saveDocumentProvider.overrideWith((ref) {
      final document = SaveDocument(ref.watch(playerStoreProvider));
      if (document.isEmpty) document.write(newGame(start, heroes));
      return document;
    }),
    // Có tài khoản thì phải chọn nhân vật rồi mới mở bản lưu.
    initialScopeProvider.overrideWith(
      (ref) => ref.watch(hasAccountsProvider) ? null : '',
    ),
    characterReaderProvider.overrideWithValue((document, playedAt) {
      final save = SaveSnapshot(document);
      final profile = save.read(profileSlice);
      return Character(
        name: profile.name,
        faceId: profile.faceId,
        level: profile.level,
        stage: save.read(campaignSlice).normalCleared,
        heroes: save.read(rosterSlice).heroes.length,
        playedAt: playedAt,
      );
    }),
    scopeOpenerProvider.overrideWith(
      (ref) => (scope) {
        // Giờ đã chơi thuộc về nhân vật sắp rời.
        ref.read(onlineSessionProvider.notifier).stop();
        ref.read(saveScopeProvider.notifier).open(scope);
        ref
          ..invalidate(saveDocumentProvider)
          ..invalidate(tutorialProvider)
          ..invalidate(homeTabProvider);
        if (scope == null) return;
        ref
          ..read(dayChangeProvider)()
          ..read(onlineSessionProvider.notifier).start();
      },
    ),
    heroArtProvider.overrideWithValue(HeroArt(manifest.listAssets().toSet())),
    heroesProvider.overrideWithValue(heroes),
    heroEconomyProvider.overrideWithValue(parseHeroEconomy(economy)),
    campaignMapProvider.overrideWithValue(
      parseCampaignMap(jsonDecode(stagesJson) as Map<String, Object?>),
    ),
    tutorialScriptProvider.overrideWithValue(
      parseTutorial(jsonDecode(tutorialJson) as List<Object?>),
    ),
    guideBookProvider.overrideWith((ref) {
      final book = parseGuide(
        jsonDecode(guideJson) as List<Object?>,
        parseTutorialStep,
      );
      if (!ref.watch(isStoreOpenProvider)) return book;
      return [
        ...book.take(book.length - 1),
        GuideGroup(book.last.title, [...book.last.topics, _storeTopic]),
      ];
    }),
    storyProvider.overrideWithValue(
      parseStory(jsonDecode(storyJson) as List<Object?>),
    ),
    recruitRulesProvider.overrideWithValue(parseRecruitRules(economy)),
    milestonesProvider.overrideWithValue(parseMilestones(economy)),
    idleRulesProvider.overrideWithValue(parseIdleRules(economy)),
    chestRulesProvider.overrideWithValue(parseChestRules(economy)),
    towerRulesProvider.overrideWithValue(parseTowerRules(town)),
    dailyBossRulesProvider.overrideWithValue(parseDailyBossRules(trials)),
    passRulesProvider.overrideWithValue(
      parsePassRules(jsonDecode(passJson) as Map<String, Object?>),
    ),
    codexRulesProvider.overrideWithValue(
      parseCodexRules(jsonDecode(codexJson) as Map<String, Object?>),
    ),
    dispatchRulesProvider.overrideWithValue(
      parseDispatchRules(jsonDecode(dispatchJson) as Map<String, Object?>),
    ),
    puzzleRulesProvider.overrideWithValue(
      parsePuzzleRules(jsonDecode(puzzlesJson) as Map<String, Object?>),
    ),
    storeCatalogProvider.overrideWithValue(
      parseStoreCatalog(jsonDecode(storeJson) as Map<String, Object?>),
    ),
    arenaRulesProvider.overrideWithValue(parseArenaRules(town)),
    questBookProvider.overrideWithValue(parseQuestBook(town)),
    lordRewardsProvider.overrideWithValue(parseLordRewards(town)),
    welfareRulesProvider.overrideWithValue(parseWelfareRules(town)),
    videoOffersProvider.overrideWithValue(parseVideoOffers(town)),
    campRulesProvider.overrideWithValue(parseCampRules(town)),
    shopStockProvider.overrideWithValue(parseShopStock(town)),
    // Nối các feature không được biết tới nhau.
    replaceProgressProvider.overrideWith(
      (ref) => (sections) {
        // Lượt chơi đang tính giờ thuộc về tiến trình cũ.
        ref.invalidate(onlineSessionProvider);
        ref
            .read(gameSaveProvider.notifier)
            .replaceAll(sections ?? newGame(start, heroes));
        ref
          ..invalidate(tutorialProvider)
          ..invalidate(homeTabProvider)
          ..read(dayChangeProvider)()
          ..read(onlineSessionProvider.notifier).start();
      },
    ),
    codexNewsProvider.overrideWith(
      (ref) => ref.watch(waitingGiftsProvider).isNotEmpty,
    ),
    heroBoostProvider.overrideWith(
      (ref, role) => ref.watch(codexBoostProvider(role)),
    ),
    isGuideWaitingProvider.overrideWith(
      (ref) =>
          () => ref.read(tutorialProvider.notifier).nextSection() != null,
    ),
    trainGoalProvider.overrideWith(
      (ref) => ref.watch(tutorialProvider)?.step.trainTo,
    ),
    playerNameProvider.overrideWith(
      (ref) => ref.watch(playerSummaryProvider).name,
    ),
    troopsProvider.overrideWith(
      (ref, kind) => ref.watch(
        kind == LineupKind.pass ? passTroopsProvider : rosterHeroesProvider,
      ),
    ),
    troopHealthProvider.overrideWith(
      (ref, kind) =>
          kind == LineupKind.pass ? ref.watch(passHealthProvider) : const {},
    ),
    maxHeroLevelProvider.overrideWith(
      (ref) => HeroTraining.maxLevel(
        isUnlocked: ref.watch(campaignProvider).isHighLevelOpen,
      ),
    ),
    idleBoostProvider.overrideWith((ref) {
      final perks = ref.watch(storePerksProvider);
      if (!ref.watch(featureOpenProvider(GameFeature.camp))) {
        return (gold: 1 + perks.gold, exp: 1 + perks.exp);
      }
      final camp = ref.watch(campProvider);
      final rules = ref.watch(campRulesProvider);
      return (
        gold: rules.boostAt(camp.levelOf(Building.hall)) + perks.gold,
        exp: rules.boostAt(camp.levelOf(Building.barracks)) + perks.exp,
      );
    }),
    idleCapacityProvider.overrideWith(
      (ref) =>
          ref.watch(idleRulesProvider).capacity +
          Duration(hours: ref.watch(storePerksProvider).idleHours),
    ),
    towerBonusProvider.overrideWith(
      (ref) => ref.watch(storePerksProvider).towerTurns,
    ),
    arenaBonusProvider.overrideWith(
      (ref) => ref.watch(storePerksProvider).arenaTurns,
    ),
    skipsVideoProvider.overrideWith(
      (ref) => ref.watch(storePerksProvider).skipsVideo,
    ),
    activityListenerProvider.overrideWith(
      (ref) =>
          (draft, activity) =>
              ref.read(storeControllerProvider).onActivity(draft, activity),
    ),
    dailyPointsListenerProvider.overrideWith(
      (ref) =>
          (draft, points) =>
              ref.read(storeControllerProvider).onDailyPoints(draft, points),
    ),
    homeLocksProvider.overrideWith(
      (ref) => {
        if (!ref.watch(featureOpenProvider(GameFeature.camp)))
          GameTab.camp: AppStrings.lockedFeature(
            AppStrings.tabCamp,
            Stage.labelOf(GameFeature.camp.unlockStage),
          ),
      },
    ),
    homeNewsProvider.overrideWith(
      (ref) => {
        if (ref.watch(hasMilestoneRewardProvider)) GameTab.campaign,
        if (ref.watch(hasHeroTodoProvider) || ref.watch(codexNewsProvider))
          GameTab.heroes,
        if (ref.watch(hasBagTodoProvider)) GameTab.bag,
        if (ref.watch(hasCampNewsProvider) ||
            ref.watch(hasDispatchNewsProvider))
          GameTab.camp,
        if (ref.watch(hasCityNewsProvider) ||
            ref.watch(hasFreeDrawProvider) ||
            ref.watch(hasRecruitMilestoneProvider))
          GameTab.city,
      },
    ),
  ];
}

/// Tiến trình ban đầu: đội sẵn sàng ra trận với các tướng khởi đầu.
Map<String, Map<String, Object?>> newGame(
  Reward start,
  Map<String, HeroProfile> heroes,
) => {
  walletSlice.name: walletSlice.encode(start.resources),
  rosterSlice.name: rosterSlice.encode(Roster.empty.recruit(start.heroes)),
  lineupsSlice.name: lineupsSlice.encode(
    const Lineups().withLineup(
      LineupKind.campaign,
      const Lineup().fill([for (final id in start.heroes) heroes[id]!]),
    ),
  ),
  profileSlice.name: profileSlice.encode(Profile(faceId: start.heroes.first)),
};

const _storeTopic = GuideTopic(
  id: 'store',
  title: StoreStrings.guideTitle,
  text: StoreStrings.guideText,
  place: GuidePlace.store,
);
