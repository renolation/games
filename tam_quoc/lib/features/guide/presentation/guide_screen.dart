import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_routes.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/drawing/game_icon.dart';
import '../../../core/widgets/back_footer.dart';
import '../../../core/widgets/game_button.dart';
import '../../../core/widgets/game_scaffold.dart';
import '../../../core/widgets/game_tab_bar.dart';
import '../../../core/widgets/game_tap.dart';
import '../../../core/widgets/hero_figure.dart';
import '../../../core/widgets/home_tab_bar.dart';
import '../../../core/widgets/paper_panel.dart';
import '../../../core/widgets/paper_row.dart';
import '../../../core/widgets/paper_tabs.dart';
import '../../../core/widgets/screen_title_bar.dart';
import '../../campaign/campaign_di.dart';
import '../../campaign/domain/entities/stage.dart';
import '../../tutorial/tutorial_di.dart';
import '../domain/entities/guide_book.dart';
import '../guide_di.dart';

/// Cẩm Nang: việc nên làm bây giờ và các mục giải thích, mỗi lần mở một mục.
class GuideScreen extends ConsumerStatefulWidget {
  const GuideScreen({this.openTopic, super.key});

  /// Mục mở sẵn, như khi đi tới từ màn thua.
  final String? openTopic;

  @override
  ConsumerState<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends ConsumerState<GuideScreen> {
  late String? _open = widget.openTopic;
  late int _group = ref
      .read(guideBookProvider)
      .indexWhere((group) => group.topics.any((topic) => topic.id == _open))
      .clamp(0, 99);

  void _goTab(GameTab tab) {
    ref.read(homeTabProvider.notifier).open(tab);
    Navigator.popUntil(context, (route) => route.isFirst);
  }

  void _goRoute(String route, [Object? argument]) =>
      unawaited(Navigator.pushNamed(context, route, arguments: argument));

  void _go(GuidePlace place) => switch (place) {
    GuidePlace.campaign => _goTab(GameTab.campaign),
    GuidePlace.heroes => _goTab(GameTab.heroes),
    GuidePlace.camp => _goTab(GameTab.camp),
    GuidePlace.recruit => _goRoute(AppRoutes.recruit),
    GuidePlace.formation => _goRoute(AppRoutes.formation),
    GuidePlace.quests => _goRoute(AppRoutes.quests),
    GuidePlace.tower => _goRoute(AppRoutes.tower),
    GuidePlace.dailyBoss => _goRoute(AppRoutes.dailyBoss),
    GuidePlace.pass => _goRoute(AppRoutes.pass),
    GuidePlace.puzzles => _goRoute(AppRoutes.puzzles),
    GuidePlace.dispatch => _goRoute(AppRoutes.dispatch),
    GuidePlace.codex => _goRoute(AppRoutes.codex),
    GuidePlace.arena => _goRoute(AppRoutes.arena),
    GuidePlace.backup => _goRoute(AppRoutes.backup),
    GuidePlace.store => _goRoute(AppRoutes.store),
  };

  void _follow(Advice advice) => switch (advice.kind) {
    AdviceKind.idle || AdviceKind.fight => _goTab(GameTab.campaign),
    AdviceKind.breakthrough => _goRoute(
      AppRoutes.heroBreakthrough,
      advice.hero!.id,
    ),
    AdviceKind.train => _goRoute(AppRoutes.heroTraining, advice.hero!.id),
    AdviceKind.gear => _goRoute(AppRoutes.heroGear, advice.hero!.id),
    AdviceKind.recruit => _goRoute(AppRoutes.recruit),
    AdviceKind.tower => _goRoute(AppRoutes.tower),
  };

  @override
  Widget build(BuildContext context) {
    final book = ref.watch(guideBookProvider);
    final advice = ref.watch(adviceProvider);
    return GameScaffold(
      background: GameBackground.room,
      header: const ScreenTitleBar(AppStrings.guide),
      bottom: const BackFooter(),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
        child: Column(
          children: [
            _AdviceCard(advice, onGo: () => _follow(advice)),
            const SizedBox(height: 12),
            PaperTabs(
              labels: [for (final group in book) group.title],
              current: _group,
              onSelected: (index) => setState(() {
                _group = index;
                _open = null;
              }),
            ),
            Expanded(
              child: PaperPanel(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                child: SingleChildScrollView(
                  key: ValueKey(_group),
                  child: Column(
                    children: [
                      for (final topic in book[_group].topics)
                        _TopicRow(
                          topic,
                          isOpen: topic.id == _open,
                          onToggle: () => setState(
                            () => _open = topic.id == _open ? null : topic.id,
                          ),
                          onGo: _go,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AdviceCard extends StatelessWidget {
  const _AdviceCard(this.advice, {required this.onGo});

  final Advice advice;
  final VoidCallback onGo;

  @override
  Widget build(BuildContext context) {
    final hero = advice.hero?.profile;
    return PaperPanel(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          if (hero != null)
            HeroFace(hero.id, hero.role, hero.faction, size: 60)
          else
            GameIconView(switch (advice.kind) {
              AdviceKind.idle => GameIcon.chest,
              AdviceKind.recruit => GameIcon.recruitOrder,
              _ => GameIcon.swords,
            }, size: 56),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.doNow,
                  style: AppTextStyles.display(20, color: AppColors.red),
                ),
                Text(
                  advice.text,
                  style: AppTextStyles.body.copyWith(fontSize: 17, height: 1.3),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GameButton(
            AppStrings.goTo,
            isSmall: true,
            width: 82,
            onPressed: onGo,
          ),
        ],
      ),
    );
  }
}

class _TopicRow extends ConsumerWidget {
  const _TopicRow(
    this.topic, {
    required this.isOpen,
    required this.onToggle,
    required this.onGo,
  });

  final GuideTopic topic;
  final bool isOpen;
  final VoidCallback onToggle;
  final ValueChanged<GuidePlace> onGo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLocked =
        ref.watch(campaignProvider).normalCleared < topic.unlockStage;
    final tutorial = ref.read(tutorialProvider.notifier);
    final place = topic.place;
    final canShow =
        isOpen &&
        !isLocked &&
        topic.steps.isNotEmpty &&
        tutorial.canReplay(topic.steps);
    return PaperRow(
      padding: EdgeInsets.only(bottom: isOpen ? 12 : 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GameTap(
            onTap: onToggle,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 50),
              child: Row(
                children: [
                  Expanded(
                    child: Text(topic.title, style: AppTextStyles.display(21)),
                  ),
                  Text(
                    isLocked
                        ? AppStrings.opensAfter(
                            Stage.labelOf(topic.unlockStage),
                          )
                        : isOpen
                        ? AppStrings.collapse
                        : AppStrings.see,
                    style: AppTextStyles.body.copyWith(
                      fontSize: 16,
                      color: isLocked ? AppColors.red : AppColors.teal,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (isOpen) ...[
            Text(
              topic.text,
              style: AppTextStyles.body.copyWith(fontSize: 18, height: 1.4),
            ),
            if (!isLocked && place != null) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                spacing: 10,
                children: [
                  if (canShow)
                    GameButton(
                      AppStrings.showMe,
                      style: GameButtonStyle.teal,
                      width: 144,
                      onPressed: () => tutorial.replay(topic.steps),
                    ),
                  GameButton(
                    AppStrings.goTo,
                    width: 100,
                    onPressed: () => onGo(place),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
