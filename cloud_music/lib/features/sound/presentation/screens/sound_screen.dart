import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/choice_chips.dart';
import '../../../../shared/widgets/layout.dart';
import '../../../../shared/widgets/setting_rows.dart';
import '../../../library/library_di.dart';
import '../../domain/equalizer.dart';
import '../../domain/sound_settings.dart';
import '../../sound_di.dart';
import '../sound_labels.dart';
import '../widgets/equalizer_card.dart';

class SoundScreen extends ConsumerWidget {
  const SoundScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(soundProvider);
    final capabilities = ref.watch(soundCapabilitiesProvider);
    final hasGain = ref.watch(hasGainProvider).value ?? false;
    final notifier = ref.read(soundProvider.notifier);
    final layout = capabilities.equalizer;
    final isPlain = !settings.highResolution;
    final canReset = isPlain && (layout != null || capabilities.canBoost);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            DetailTopBar(
              trailing: canReset
                  ? TextButton(
                      onPressed: notifier.reset,
                      style: TextButton.styleFrom(
                        foregroundColor: context.colors.accent,
                      ),
                      child: const Text(AppStrings.reset),
                    )
                  : null,
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.only(bottom: 24),
                children: [
                  if (layout == null) ...[
                    const ScreenHeader(title: AppStrings.sound),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: screenPadding),
                      child: Panel(
                        padding: EdgeInsets.all(16),
                        child: Text(AppStrings.noEqualizer),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ] else ...[
                    _EqualizerSwitch(
                      isOn: isPlain && settings.isEqualizerOn,
                      onChanged: isPlain
                          ? (on) => notifier.setEqualizerOn(enabled: on)
                          : null,
                    ),
                    // Các dải và kiểu có sẵn đều tự bật bộ chỉnh âm, nên ẩn hẳn
                    // khi nó không dùng được.
                    if (isPlain) ...[
                      ChoiceChips(
                        values: EqualizerPreset.values,
                        labelOf: (preset) => preset.label,
                        selected: settings.preset,
                        onSelected: notifier.selectPreset,
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          screenPadding,
                          12,
                          screenPadding,
                          12,
                        ),
                        child: EqualizerCard(
                          layout: layout,
                          gains: settings.curve.gainsFor(layout),
                          isOn: settings.isEqualizerOn,
                          onChanged: (band, gain) =>
                              notifier.setBand(band, gain, save: false),
                          onChangeEnd: notifier.save,
                        ),
                      ),
                    ],
                  ],
                  if (capabilities.canUseHighResolution) ...[
                    SwitchRow(
                      title: AppStrings.highResolution,
                      body: AppStrings.highResolutionBody,
                      value: settings.highResolution,
                      onChanged: (on) =>
                          notifier.setHighResolution(enabled: on),
                    ),
                    if (!isPlain)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(
                          screenPadding,
                          12,
                          screenPadding,
                          12,
                        ),
                        child: Text(AppStrings.highResolutionOn),
                      ),
                  ],
                  if (capabilities.canBoost)
                    _BoostRow(
                      decibels: isPlain ? settings.boostDb : 0,
                      onChanged: isPlain
                          ? (db) => notifier.setBoost(db, save: false)
                          : null,
                      onChangeEnd: notifier.save,
                    ),
                  // Không có số liệu ReplayGain thì công tắc này chẳng làm gì.
                  if (hasGain)
                    SwitchRow(
                      title: AppStrings.evenOut,
                      body: AppStrings.evenOutBody,
                      value: settings.evenOut,
                      onChanged: (on) => notifier.setEvenOut(enabled: on),
                    ),
                  if (capabilities.canSkipSilence)
                    SwitchRow(
                      title: AppStrings.skipSilence,
                      body: AppStrings.skipSilenceBody,
                      value: isPlain && settings.skipSilence,
                      onChanged: isPlain
                          ? (on) => notifier.setSkipSilence(enabled: on)
                          : null,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EqualizerSwitch extends StatelessWidget {
  const _EqualizerSwitch({required this.isOn, required this.onChanged});

  final bool isOn;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(screenPadding, 0, screenPadding, 12),
    child: SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Semantics(
        header: true,
        child: Text(
          AppStrings.equalizer,
          style: Theme.of(context).textTheme.headlineLarge,
        ),
      ),
      value: isOn,
      onChanged: onChanged,
    ),
  );
}

class _BoostRow extends StatelessWidget {
  const _BoostRow({
    required this.decibels,
    required this.onChanged,
    required this.onChangeEnd,
  });

  final int decibels;
  final ValueChanged<int>? onChanged;
  final VoidCallback onChangeEnd;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final style = Theme.of(context).textTheme.titleMedium;
    final value = AppStrings.decibels(decibels.toDouble());
    return DividedRow(
      child: Column(
        children: [
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: Text(AppStrings.volumeBoost, style: style)),
              Text(value, style: style?.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              activeTrackColor: colors.accent,
              inactiveTrackColor: colors.outline,
              thumbColor: colors.accent,
              overlayColor: colors.accent.withValues(alpha: 0.12),
              activeTickMarkColor: Colors.transparent,
              inactiveTickMarkColor: Colors.transparent,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
              // Thanh thẳng lề với chữ phía trên.
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            child: Slider(
              value: decibels.toDouble(),
              max: SoundSettings.maxBoostDb.toDouble(),
              divisions: SoundSettings.maxBoostDb,
              semanticFormatterCallback: (_) =>
                  '${AppStrings.volumeBoost}, $value',
              onChanged: onChanged == null
                  ? null
                  : (value) => onChanged!(value.round()),
              onChangeEnd: (_) => onChangeEnd(),
            ),
          ),
        ],
      ),
    );
  }
}
