import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_strings.dart';
import '../../core/core_di.dart';
import '../../core/entities/game_feature.dart';
import '../../core/entities/game_resource.dart';
import '../battle/domain/entities/lineup.dart';
import '../campaign/campaign_di.dart';
import '../heroes/domain/entities/roster_hero.dart';
import '../heroes/domain/services/hero_training.dart';
import '../heroes/heroes_di.dart';
import 'domain/entities/guide_book.dart';

/// `main` nạp dữ liệu rồi override trước khi vẽ màn đầu tiên.
final guideBookProvider = Provider<List<GuideGroup>>(
  (ref) => throw StateError('guideBookProvider must be overridden'),
);

/// Việc có lợi nhất lúc này. Có [hero] thì mở thẳng màn chăm tướng đó.
typedef Advice = ({String text, AdviceKind kind, RosterHero? hero});

enum AdviceKind { idle, breakthrough, gear, recruit, train, fight, tower }

/// Kho treo máy đầy tới mức này thì nhắc vào nhận.
const _nearlyFull = 0.75;

final adviceProvider = Provider.autoDispose<Advice>((ref) {
  // Mọi việc bên dưới đều đổi theo tiến trình.
  ref.watch(gameSaveProvider);
  bool isOpen(GameFeature feature) => ref.watch(featureOpenProvider(feature));

  if (isOpen(GameFeature.idle)) {
    final store = ref.read(campaignControllerProvider).idleStore();
    if (store.time >= store.capacity * _nearlyFull) {
      return (text: AppStrings.adviceIdle, kind: AdviceKind.idle, hero: null);
    }
  }
  final team = ref
      .watch(squadProvider(LineupKind.campaign))
      .heroes
      .values
      .toList();
  for (final hero in team) {
    if (ref.watch(heroTodoProvider(hero.id)).breakthrough) {
      return (
        text: AppStrings.adviceBreakthrough(hero.profile.name),
        kind: AdviceKind.breakthrough,
        hero: hero,
      );
    }
  }
  if (isOpen(GameFeature.equipment)) {
    for (final hero in team) {
      if (ref.watch(heroTodoProvider(hero.id)).gear) {
        return (
          text: AppStrings.adviceGear(hero.profile.name),
          kind: AdviceKind.gear,
          hero: hero,
        );
      }
    }
  }
  final wallet = ref.watch(walletProvider);
  if (wallet[GameResource.recruitOrder] >= 10) {
    return (
      text: AppStrings.adviceRecruit,
      kind: AdviceKind.recruit,
      hero: null,
    );
  }
  final next = ref.watch(nextStageProvider);
  if (next == null) {
    return (text: AppStrings.adviceTower, kind: AdviceKind.tower, hero: null);
  }
  final training = ref.watch(heroTrainingProvider);
  for (final hero in team) {
    if (training.levelBlock(hero.owned, wallet) == TrainingBlock.none) {
      return (
        text: AppStrings.adviceTrain(hero.profile.name, next.label),
        kind: AdviceKind.train,
        hero: hero,
      );
    }
  }
  return (
    text: AppStrings.adviceFight(next.label),
    kind: AdviceKind.fight,
    hero: null,
  );
});
