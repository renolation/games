import '../../../core/constants/app_strings.dart';
import '../domain/entities/pass_effect.dart';
import '../domain/entities/pass_rules.dart';

/// Kể đủ được gì, mất gì của một lựa chọn, để người chơi biết trước khi bấm.
String effectText(PassEffect effect) {
  final text = [
    if (effect.merit < 0) AppStrings.effectPay(-effect.merit),
    if (effect.hurt > 0) AppStrings.effectHurt(effect.hurt),
    if (effect.skipsBattle) AppStrings.effectSkip,
    if (effect.heal > 0) AppStrings.effectHeal(effect.heal),
    if (effect.revive > 0) AppStrings.effectRevive(effect.revive),
    if (effect.buff case final tier?)
      AppStrings.effectBuff(AppStrings.passTier(tier.index)),
    if (effect.merit > 0) AppStrings.effectMerit(effect.merit),
    if (effect.rerolls > 0) AppStrings.effectReroll,
  ].join(', ');
  return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
}

/// "Quan 3, chặng 4" từ số chặng đã qua.
String stepText(int steps) => steps == 0
    ? AppStrings.passNoStep
    : AppStrings.passStep(
        (steps - 1) ~/ PassRules.layers + 1,
        (steps - 1) % PassRules.layers + 1,
      );
