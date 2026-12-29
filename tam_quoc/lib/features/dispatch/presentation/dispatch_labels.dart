import '../../../core/constants/app_strings.dart';
import '../domain/entities/dispatch_rules.dart';

/// "cần 3 tướng, có 1 Mưu, 1 phe Thục".
String jobNeeds(DispatchJob job) => [
  AppStrings.needHeroes(job.heroCount),
  if (job.roles.isNotEmpty || job.faction != null)
    AppStrings.needsAmong([
      for (final role in job.roles) AppStrings.role(role),
      if (job.faction case final faction?) AppStrings.ofFaction(faction),
    ]),
].join(', ');
