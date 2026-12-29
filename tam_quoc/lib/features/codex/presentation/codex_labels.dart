import '../../../core/constants/app_strings.dart';
import '../../battle/domain/entities/stat_boost.dart';
import '../domain/entities/codex_rules.dart';

/// "+6% máu, +4% công"; bỏ phần bằng 0.
String boostText(StatBoost boost) => boost.isNone
    ? AppStrings.codexNoBoost
    : [
        for (final stat in BoostStat.values)
          if (boost[stat] > 0) AppStrings.boost(stat.index, boost[stat]),
      ].join(', ');

String bondTarget(HeroBond bond) => switch (bond.role) {
  null => AppStrings.wholeTeam,
  final role => AppStrings.heroesOfRole(role),
};
