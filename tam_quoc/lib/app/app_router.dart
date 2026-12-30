import 'package:material_ui/material_ui.dart';

import '../core/constants/app_routes.dart';
import '../features/account/presentation/account_screen.dart';
import '../features/account/presentation/server_tests_screen.dart';
import '../features/account/presentation/servers_screen.dart';
import '../features/ads/presentation/videos_screen.dart';
import '../features/arena/presentation/arena_screen.dart';
import '../features/battle/domain/entities/battle_mission.dart';
import '../features/battle/domain/entities/lineup.dart';
import '../features/battle/presentation/battle_screen.dart';
import '../features/battle/presentation/formation_screen.dart';
import '../features/camp/domain/entities/camp.dart';
import '../features/camp/presentation/building_screen.dart';
import '../features/camp/presentation/forge_screen.dart';
import '../features/camp/presentation/shop_screen.dart';
import '../features/campaign/presentation/chapters_screen.dart';
import '../features/campaign/presentation/milestones_screen.dart';
import '../features/codex/presentation/codex_hero_screen.dart';
import '../features/codex/presentation/codex_screen.dart';
import '../features/daily_boss/domain/entities/daily_boss.dart';
import '../features/daily_boss/presentation/daily_boss_result_screen.dart';
import '../features/daily_boss/presentation/daily_boss_screen.dart';
import '../features/dispatch/presentation/dispatch_crew_screen.dart';
import '../features/dispatch/presentation/dispatch_screen.dart';
import '../features/guide/presentation/guide_screen.dart';
import '../features/heroes/presentation/hero_breakthrough_screen.dart';
import '../features/heroes/presentation/hero_gear_screen.dart';
import '../features/heroes/presentation/hero_screen.dart';
import '../features/heroes/presentation/hero_stars_screen.dart';
import '../features/heroes/presentation/hero_training_screen.dart';
import '../features/heroes/presentation/heroes_screen.dart';
import '../features/heroes/presentation/sell_gear_screen.dart';
import '../features/inventory/presentation/chest_screen.dart';
import '../features/inventory/presentation/widgets/use_popups.dart';
import '../features/mail/presentation/mail_screen.dart';
import '../features/pass/presentation/pass_buff_screen.dart';
import '../features/pass/presentation/pass_end_screen.dart';
import '../features/pass/presentation/pass_screen.dart';
import '../features/pass/presentation/pass_shop_screen.dart';
import '../features/pass/presentation/pass_stop_screen.dart';
import '../features/profile/presentation/backup_screen.dart';
import '../features/profile/presentation/naming_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import '../features/profile/presentation/settings_screen.dart';
import '../features/puzzle/presentation/puzzle_list_screen.dart';
import '../features/puzzle/presentation/puzzle_result_screen.dart';
import '../features/puzzle/presentation/puzzle_screen.dart';
import '../features/puzzle/puzzle_di.dart';
import '../features/quests/presentation/quests_screen.dart';
import '../features/recruit/presentation/draw_screen.dart';
import '../features/recruit/presentation/recruit_screen.dart';
import '../features/recruit/recruit_di.dart';
import '../features/store/presentation/first_pay_screen.dart';
import '../features/store/presentation/store_limit_screen.dart';
import '../features/store/presentation/store_screen.dart';
import '../features/store/presentation/total_pay_screen.dart';
import '../features/store/store_di.dart';
import '../features/story/presentation/boss_talk_screen.dart';
import '../features/story/presentation/chapter_end_screen.dart';
import '../features/story/presentation/chapter_intro_screen.dart';

import '../features/story/presentation/prologue_screen.dart';
import '../features/story/presentation/story_screen.dart';
import '../features/tower/presentation/tower_screen.dart';
import '../features/trials/presentation/trials_screen.dart';
import '../features/welfare/presentation/login_screen.dart';
import '../features/welfare/presentation/online_screen.dart';
import '../features/welfare/presentation/welfare_screen.dart';
import 'fade_route.dart';
import 'first_screen.dart';
import 'home_screen.dart';

/// Nơi duy nhất biết màn hình của mọi feature, để các feature không phải
/// import presentation của nhau.
Route<void> onGenerateRoute(RouteSettings settings) {
  final Widget screen = switch ((settings.name, settings.arguments)) {
    (AppRoutes.battle, final BattleMission mission) => BattleScreen(mission),
    (AppRoutes.hero, final String heroId) => HeroScreen(heroId),
    (AppRoutes.heroTraining, final String heroId) => HeroTrainingScreen(heroId),
    (AppRoutes.heroBreakthrough, final String heroId) => HeroBreakthroughScreen(
      heroId,
    ),
    (AppRoutes.heroStars, final String heroId) => HeroStarsScreen(heroId),
    (AppRoutes.heroGear, final String heroId) => HeroGearScreen(heroId),
    (AppRoutes.chest, final OpenedChests opened) => ChestScreen(opened),
    (AppRoutes.sellGear, _) => const SellGearScreen(),
    (AppRoutes.heroes, _) => const HeroesScreen(),
    (AppRoutes.formation, final LineupKind kind) => FormationScreen(kind: kind),
    (AppRoutes.formation, _) => const FormationScreen(),
    (AppRoutes.tower, _) => const TowerScreen(),
    (AppRoutes.arena, _) => const ArenaScreen(),
    (AppRoutes.trials, _) => const TrialsScreen(),
    (AppRoutes.dailyBoss, _) => const DailyBossScreen(),
    (AppRoutes.dailyBossResult, final DailyBossResult result) =>
      DailyBossResultScreen(result),
    (AppRoutes.codex, _) => const CodexScreen(),
    (AppRoutes.codexHero, final String heroId) => CodexHeroScreen(heroId),
    (AppRoutes.puzzles, _) => const PuzzleListScreen(),
    (AppRoutes.puzzle, final int index) => PuzzleScreen(index),
    (AppRoutes.puzzleResult, final PuzzleOutcome outcome) => PuzzleResultScreen(
      outcome,
    ),
    (AppRoutes.dispatch, _) => const DispatchScreen(),
    (AppRoutes.dispatchCrew, final String jobId) => DispatchCrewScreen(jobId),
    (AppRoutes.pass, _) => const PassScreen(),
    (AppRoutes.passBuff, _) => const PassBuffScreen(),
    (AppRoutes.passStop, final int index) => PassStopScreen(index),
    (AppRoutes.passEnd, _) => const PassEndScreen(),
    (AppRoutes.passShop, _) => const PassShopScreen(),
    (AppRoutes.mail, _) => const MailScreen(),
    (AppRoutes.quests, _) => const QuestsScreen(),
    (AppRoutes.welfare, _) => const WelfareScreen(),
    (AppRoutes.login, _) => const LoginScreen(),
    (AppRoutes.videos, _) => const VideosScreen(),
    (AppRoutes.online, _) => const OnlineScreen(),
    (AppRoutes.guide, final Object? topic) => GuideScreen(
      openTopic: topic is String ? topic : null,
    ),
    (AppRoutes.profile, _) => const ProfileScreen(),
    (AppRoutes.settings, _) => const SettingsScreen(),
    (AppRoutes.backup, _) => const BackupScreen(),
    (AppRoutes.building, final Building building) => BuildingScreen(building),
    (AppRoutes.forge, _) => const ForgeScreen(),
    (AppRoutes.shop, _) => const ShopScreen(),
    (AppRoutes.store, final StoreTab tab) => StoreScreen(tab: tab),
    (AppRoutes.store, _) => const StoreScreen(),
    (AppRoutes.firstPay, _) => const FirstPayScreen(),
    (AppRoutes.totalPay, _) => const TotalPayScreen(),
    (AppRoutes.storeLimit, _) => const StoreLimitScreen(),
    (AppRoutes.chapters, _) => const ChaptersScreen(),
    (AppRoutes.story, _) => const StoryScreen(),
    (AppRoutes.chapterIntro, final int chapter) => ChapterIntroScreen(chapter),
    (AppRoutes.bossTalk, final BattleMission mission) => BossTalkScreen(
      mission,
    ),
    (AppRoutes.chapterEnd, final int chapter) => ChapterEndScreen(chapter),
    (AppRoutes.milestones, _) => const MilestonesScreen(),
    (AppRoutes.opening, _) => const FirstScreen(),
    (AppRoutes.servers, _) => const ServersScreen(),
    (AppRoutes.account, _) => const AccountScreen(),
    (AppRoutes.serverTests, _) => const ServerTestsScreen(),
    (AppRoutes.prologue, _) => const PrologueScreen(),
    (AppRoutes.naming, _) => const NamingScreen(),
    (AppRoutes.recruit, _) => const RecruitScreen(),
    (AppRoutes.recruitResult, final DrawnHeroes drawn) => DrawScreen(drawn),
    _ => const HomeScreen(),
  };
  return FadePageRoute<void>(settings: settings, builder: (_) => screen);
}
